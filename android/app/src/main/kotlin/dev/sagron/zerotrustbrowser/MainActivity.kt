package dev.sagron.zerotrustbrowser

import android.Manifest
import bz.zerotrust.core.ZtScreenGuard
import android.app.PictureInPictureParams
import android.app.role.RoleManager
import android.content.ActivityNotFoundException
import android.content.ComponentCallbacks2
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Rect
import android.net.ConnectivityManager
import android.graphics.drawable.Icon
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.print.PrintAttributes
import android.print.PrintManager
import android.provider.ContactsContract
import android.provider.Settings
import android.util.Rational
import android.speech.RecognizerIntent
import android.view.View
import android.view.ViewGroup
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.view.WindowManager
import android.view.autofill.AutofillManager
import android.webkit.CookieManager
import android.webkit.URLUtil
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebStorage
import android.webkit.WebView
import android.widget.FrameLayout
import androidx.webkit.ProfileStore
import androidx.webkit.WebViewCompat
import com.google.zxing.integration.android.IntentIntegrator
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMessageCodec
import io.flutter.plugin.platform.PlatformView
import io.flutter.plugin.platform.PlatformViewFactory
import java.security.MessageDigest
import java.util.concurrent.Executors

/**
 * The browser shell. Tabs ([ZtTab]) live here, keyed by the id Dart gives
 * them, and are shown through the `zt_browser/tab` platform view. Everything
 * else goes over the `zt_browser/engine` channel: tab commands from Dart,
 * tab events (state, favicon, downloads, links) back to Dart.
 */
class MainActivity : FlutterFragmentActivity(), ZtTab.TabHost {
    private var channel: MethodChannel? = null
    private val tabs = HashMap<String, ZtTab>()
    private val main = Handler(Looper.getMainLooper())
    private val io = Executors.newSingleThreadExecutor()

    /** B39: whether the files being picked for the vault are moved (not copied). */
    private var vaultImportMove = false

    /** A link from another app (VIEW, web search, shared text), until Dart takes it. */
    private var pendingUrl: String? = null

    /** A tap on the search bar widget (search, voice, private, qr), until Dart takes it. */
    private var pendingWidgetAction: String? = null
    private var fileCallback: ValueCallback<Array<Uri>>? = null
    private var fullscreenView: View? = null
    private var fullscreenHidden: (() -> Unit)? = null

    /** Tabs unloaded to save memory: their history, to restore on return. */
    private val savedStates = HashMap<String, Bundle>()
    private val lastUsed = HashMap<String, Long>()
    private var currentTab: String? = null

    /** Site permission questions waiting for the user (Dart). */
    private val asks = HashMap<Int, Pair<List<String>, (Set<String>) -> Unit>>()
    private var nextAsk = 1
    private var runtimeAsk: Pair<Set<String>, (Set<String>) -> Unit>? = null

    /** Dart calls waiting for another app or screen (QR, voice, file). */
    private val waiting = HashMap<Int, MethodChannel.Result>()

    private lateinit var downloads: Downloads
    private lateinit var downloadEngine: DownloadEngine

    /** Downloads waiting for the person to say save or cancel (B35). */
    private val pendingDownloads = HashMap<Int, PendingDownload>()
    private var nextDownloadRequest = 1
    private val downloadFinished: (DownloadEngine.Job) -> Unit = { job -> onDownloadFinished(job) }
    private lateinit var readAloud: ReadAloud
    private var readAloudPrivate = false

    /** B16: on-device translation, started the first time a page is translated. */
    private val translator by lazy { Translator(this) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        downloadEngine = DownloadEngine.get(this)
        downloads = Downloads(this, downloadEngine)
        downloadEngine.onFinished.add(downloadFinished)
        readAloud = ReadAloud(this) { state -> onReadAloud(state) }
        MediaHub.control = { command -> mediaControl(command) }
        pendingUrl = linkFrom(intent)
        pendingWidgetAction = SearchWidgetProvider.actionFrom(intent)
        if (pendingWidgetAction == "fire") fireNow()
        Blocker.onLoaded = {
            PageScripts.invalidate()
            for (t in tabs.values) t.refreshScripts()
        }
        Blocker.load(this)
        SafeBrowsing.load(this)
        UserScripts.onChanged = { for (t in tabs.values) t.refreshUserScripts() }
        // A private profile left over from a crash: nothing may survive it.
        deletePrivateProfileIfUnused()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        val widgetAction = SearchWidgetProvider.actionFrom(intent)
        if (widgetAction != null) {
            pendingWidgetAction = widgetAction
            if (widgetAction == "fire") fireNow()
            channel?.invokeMethod("openPending", null)
            return
        }
        pendingUrl = linkFrom(intent) ?: return
        channel?.invokeMethod("openPending", null)
    }

    private fun isOwnAuthLink(uri: Uri?): Boolean =
        uri != null && uri.scheme == "https" && uri.host == "zerotrust.bz" &&
            uri.path.orEmpty().startsWith("/auth/browser/")

    private fun linkFrom(intent: Intent?): String? {
        if (intent == null) return null
        return when (intent.action) {
            // Our own password-reset link is for the account, not a page to
            // show: supabase_flutter picks it up (see EmailLinks).
            Intent.ACTION_VIEW -> intent.dataString.takeUnless { isOwnAuthLink(intent.data) }
            Intent.ACTION_WEB_SEARCH -> intent.getStringExtra("query")
            Intent.ACTION_SEND -> intent.getStringExtra(Intent.EXTRA_TEXT)
            Intent.ACTION_PROCESS_TEXT -> intent.getCharSequenceExtra(Intent.EXTRA_PROCESS_TEXT)?.toString()
            else -> null
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val ch = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "zt_browser/engine")
        channel = ch
        flutterEngine.platformViewsController.registry
            .registerViewFactory("zt_browser/tab", TabViewFactory())
        ch.setMethodCallHandler { call, result ->
            try {
                val tabId = call.argument<String>("tabId")
                val tab = tabId?.let { tabs[it] }
                when (call.method) {
                    "consumePending" -> {
                        result.success(pendingUrl)
                        pendingUrl = null
                    }
                    "consumeWidgetAction" -> {
                        result.success(pendingWidgetAction)
                        pendingWidgetAction = null
                    }
                    "createTab" -> {
                        if (tabId != null && tab == null) {
                            val t = ZtTab(
                                this, tabId,
                                isPrivate = call.argument<Boolean>("private") ?: false,
                                desktop = call.argument<Boolean>("desktop") ?: false,
                                events = { type, data -> tabEvent(tabId, type, data) },
                                host = this,
                                identity = Identity.target(this, call.argument<Map<String, Any?>>("identity")),
                            )
                            tabs[tabId] = t
                            lastUsed[tabId] = System.currentTimeMillis()
                            val saved = savedStates.remove(tabId)
                            val url = call.argument<String>("url")
                            if (saved == null || !t.restore(saved, url)) {
                                url?.let { t.load(it) }
                            }
                        }
                        result.success(null)
                    }
                    "closeTab" -> {
                        if (tab != null) {
                            tabs.remove(tabId)
                            tab.destroy()
                        }
                        savedStates.remove(tabId)
                        lastUsed.remove(tabId)
                        // Also after a crash, when the WebView is already gone.
                        deletePrivateProfileIfUnused()
                        endPrivateDownloadsIfUnused()
                        result.success(null)
                    }
                    "select" -> {
                        currentTab = tabId
                        if (tabId != null) lastUsed[tabId] = System.currentTimeMillis()
                        tab?.shown()
                        unloadOldTabs(MAX_LIVE_TABS)
                        result.success(null)
                    }
                    "exitFullscreen" -> {
                        hideFullscreen()
                        result.success(null)
                    }
                    "load" -> { tab?.load(call.argument<String>("url") ?: ""); result.success(null) }
                    "loadInsecure" -> { tab?.loadInsecure(call.argument<String>("url") ?: ""); result.success(null) }
                    "loadHtml" -> {
                        tab?.loadHtml(
                            call.argument<String>("html") ?: "",
                            call.argument<String>("baseUrl") ?: "about:blank",
                            call.argument<Boolean>("reader") ?: false,
                        )
                        result.success(null)
                    }
                    "article" -> {
                        if (tab == null) result.success(null) else tab.extractArticle { result.success(it) }
                    }
                    "back" -> { tab?.back(); result.success(null) }
                    "forward" -> { tab?.forward(); result.success(null) }
                    "reload" -> { tab?.reload(); result.success(null) }
                    "stop" -> { tab?.webView?.stopLoading(); result.success(null) }
                    "setDesktop" -> { tab?.setDesktop(call.argument<Boolean>("on") ?: false); result.success(null) }
                    "find" -> {
                        tab?.webView?.findAllAsync(call.argument<String>("text") ?: "")
                        result.success(null)
                    }
                    "findNext" -> {
                        tab?.webView?.findNext(call.argument<Boolean>("forward") ?: true)
                        result.success(null)
                    }
                    "clearFind" -> { tab?.webView?.clearMatches(); result.success(null) }
                    "state" -> { tab?.sendState(); result.success(null) }
                    "setPrivacy" -> {
                        Blocker.enabled = call.argument<Boolean>("blockTrackers") ?: true
                        Blocker.hideElements = call.argument<Boolean>("hideElements") ?: true
                        Blocker.allowedSites = sites(call.argument<List<String>>("allowedSites"))
                        ZtTab.httpsOnly = call.argument<Boolean>("httpsOnly") ?: true
                        ZtTab.jsOffSites = sites(call.argument<List<String>>("javascriptOff"))
                        PageScripts.fingerprinting = call.argument<Boolean>("fingerprinting") ?: true
                        LinkCleaner.enabled = call.argument<Boolean>("stripTracking") ?: true
                        SafeBrowsing.enabled = call.argument<Boolean>("safeBrowsing") ?: true
                        call.argument<List<String>>("trackingParams")?.let { LinkCleaner.params = it.toSet() }
                        call.argument<List<String>>("trackingPrefixes")?.let { LinkCleaner.prefixes = it }
                        call.argument<List<Map<String, String>>>("redirectWrappers")?.let { list ->
                            LinkCleaner.wrappers = list.map {
                                LinkCleaner.Wrapper(it["host"] ?: "", it["path"] ?: "/", it["param"] ?: "")
                            }.filter { it.host.isNotEmpty() && it.param.isNotEmpty() }
                        }
                        PageScripts.invalidate()
                        for (t in tabs.values) t.refreshScripts()
                        result.success(null)
                    }
                    "setDisplay" -> {
                        ZtTab.textZoom = call.argument<Int>("textZoom") ?: 100
                        ZtTab.darkPages = call.argument<Boolean>("darkPages") ?: true
                        ZtTab.pullToRefresh = call.argument<Boolean>("pullToRefresh") ?: true
                        for (t in tabs.values) t.applyDisplay()
                        result.success(null)
                    }
                    "siteOf" -> result.success(Blocker.siteOf((call.argument<String>("host") ?: "").lowercase()))
                    "blocklistSize" -> result.success(Blocker.size())
                    "blocklistInfo" -> result.success(
                        mapOf(
                            "size" to Blocker.size(),
                            "date" to Blocker.listDate,
                            "updated" to Blocker.fromUpdate,
                            "file" to Blocker.updateFile(this).absolutePath,
                        ),
                    )
                    "safetyInfo" -> result.success(
                        mapOf(
                            "size" to SafeBrowsing.size(),
                            "date" to SafeBrowsing.listDate,
                            "file" to SafeBrowsing.file(this).absolutePath,
                        ),
                    )
                    "reloadSafetyList" -> {
                        SafeBrowsing.reload(this)
                        result.success(null)
                    }
                    "safetyLabels" -> {
                        @Suppress("UNCHECKED_CAST")
                        SafeBrowsing.labels = (call.argument<Map<String, String>>("labels") ?: emptyMap())
                        result.success(null)
                    }
                    "reloadBlocklist" -> {
                        Blocker.reload(this)
                        result.success(null)
                    }
                    "privateProfileSupported" -> result.success(ZtTab.privateProfileSupported())
                    "clearBrowsingData" -> {
                        clearBrowsingData()
                        result.success(null)
                    }
                    "answerPermission" -> {
                        answerPermission(
                            call.argument<Int>("requestId") ?: 0,
                            (call.argument<List<String>>("allowed") ?: emptyList()).toSet(),
                        )
                        result.success(null)
                    }
                    "openExternal" -> result.success(openExternal(call.argument<String>("url") ?: ""))
                    "isDefaultBrowser" -> result.success(isDefaultBrowser())
                    "openDefaultBrowserSettings" -> {
                        openDefaultBrowserSettings()
                        result.success(null)
                    }
                    "downloads" -> result.success(downloads.list())
                    "startDownload" -> result.success(
                        startDownload(
                            call.argument<Int>("requestId") ?: 0,
                            call.argument<String>("name"),
                            call.argument<Boolean>("keepPrivate") ?: true,
                            call.argument<Boolean>("openWhenDone") ?: false,
                        ),
                    )
                    "dismissDownload" -> {
                        pendingDownloads.remove(call.argument<Int>("requestId") ?: 0)?.release()
                        result.success(null)
                    }
                    "pauseDownload" -> {
                        downloadEngine.pause(call.argument<String>("key") ?: "")
                        result.success(null)
                    }
                    "resumeDownload" -> {
                        resumeDownload(call.argument<String>("key") ?: "")
                        result.success(null)
                    }
                    "saveDownloadToPhone" -> {
                        val key = call.argument<String>("key") ?: ""
                        io.execute {
                            val ok = downloadEngine.saveToPhone(key)
                            main.post { result.success(ok) }
                        }
                    }
                    "downloadLabels" -> {
                        downloadEngine.labels = call.argument<Map<String, String>>("labels") ?: emptyMap()
                        result.success(null)
                    }
                    "openDownload", "shareDownload" -> {
                        val key = call.argument<String>("key") ?: ""
                        // A private file is decrypted to a temporary copy first,
                        // off the main thread; then the app or share sheet opens.
                        io.execute {
                            downloadEngine.privateCopy(key)
                            main.post {
                                result.success(if (call.method == "openDownload") downloads.open(key) else downloads.share(key))
                            }
                        }
                    }
                    "showDownloadsFolder" -> result.success(downloads.showFolder())
                    "forgetDownloads" -> {
                        val keys = call.argument<List<String>>("keys") ?: emptyList()
                        io.execute {
                            downloads.forget(keys)
                            main.post { result.success(null) }
                        }
                    }
                    "renameDownload" -> {
                        val key = call.argument<String>("key") ?: ""
                        val name = call.argument<String>("name") ?: ""
                        io.execute {
                            val ok = downloadEngine.rename(key, name)
                            main.post { result.success(ok) }
                        }
                    }
                    "setDownloadRules" -> {
                        downloadEngine.wifiOnly = call.argument<Boolean>("wifiOnly") ?: false
                        downloadEngine.maxParallel = call.argument<Int>("maxParallel") ?: 3
                        downloadEngine.autoDeleteDays = call.argument<Int>("autoDeleteDays") ?: 0
                        io.execute { downloadEngine.deleteOld() }
                        result.success(null)
                    }
                    // B39: the download vault.
                    // W13: the quick links widget's links, as JSON [{title, url}].
                    "setWidgetLinks" -> {
                        val json = call.argument<String>("links") ?: "[]"
                        io.execute {
                            LinksWidgetProvider.save(this, json)
                            main.post { result.success(null) }
                        }
                    }
                    "vaultList" -> io.execute {
                        val list = DownloadVault.get(this).list()
                        main.post { result.success(list) }
                    }
                    "vaultAddDownload" -> {
                        val key = call.argument<String>("key") ?: ""
                        io.execute {
                            val ok = DownloadVault.get(this).addDownload(downloadEngine, key)
                            main.post { result.success(ok) }
                        }
                    }
                    "vaultImport" -> {
                        vaultImportMove = call.argument<Boolean>("move") ?: false
                        waiting.remove(REQUEST_VAULT_IMPORT)?.success(mapOf("added" to 0, "kept" to 0))
                        try {
                            waiting[REQUEST_VAULT_IMPORT] = result
                            @Suppress("DEPRECATION")
                            startActivityForResult(
                                Intent(Intent.ACTION_OPEN_DOCUMENT)
                                    .addCategory(Intent.CATEGORY_OPENABLE)
                                    .setType("*/*")
                                    .putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true),
                                REQUEST_VAULT_IMPORT,
                            )
                            systemUi(true)
                        } catch (e: ActivityNotFoundException) {
                            waiting.remove(REQUEST_VAULT_IMPORT)
                            result.success(mapOf("added" to 0, "kept" to 0))
                        }
                    }
                    "vaultOpen", "vaultShare" -> {
                        val id = call.argument<String>("id") ?: ""
                        val open = call.method == "vaultOpen"
                        io.execute {
                            val vault = DownloadVault.get(this)
                            val r = if (open) vault.open(id) else vault.share(id)
                            main.post { result.success(r) }
                        }
                    }
                    // B40: send a download to ZT Notes or to my other devices.
                    "sendDownloadTo" -> {
                        val key = call.argument<String>("key") ?: ""
                        val pkg = call.argument<String>("package") ?: ""
                        io.execute {
                            downloadEngine.privateCopy(key)
                            main.post { result.success(downloads.share(key, pkg)) }
                        }
                    }
                    "vaultSendTo" -> {
                        val id = call.argument<String>("id") ?: ""
                        val pkg = call.argument<String>("package") ?: ""
                        io.execute {
                            val r = DownloadVault.get(this).share(id, pkg)
                            main.post { result.success(r) }
                        }
                    }
                    "downloadBytes" -> {
                        val key = call.argument<String>("key") ?: ""
                        val max = (call.argument<Number>("max") ?: 0).toLong()
                        io.execute {
                            val job = downloadEngine.job(key)
                            val bytes = if (job == null || job.bytes > max) {
                                null
                            } else {
                                try {
                                    downloadEngine.openInput(key)?.use { input ->
                                        val out = java.io.ByteArrayOutputStream()
                                        val buf = ByteArray(64 * 1024)
                                        var total = 0L
                                        while (true) {
                                            val n = input.read(buf)
                                            if (n < 0) break
                                            total += n
                                            if (total > max) return@use null
                                            out.write(buf, 0, n)
                                        }
                                        out.toByteArray()
                                    }
                                } catch (e: Exception) {
                                    null
                                }
                            }
                            main.post { result.success(bytes) }
                        }
                    }
                    "vaultBytes" -> {
                        val id = call.argument<String>("id") ?: ""
                        val max = (call.argument<Number>("max") ?: 0).toLong()
                        io.execute {
                            val bytes = try { DownloadVault.get(this).bytes(id, max) } catch (e: Exception) { null }
                            main.post { result.success(bytes) }
                        }
                    }
                    "saveBytesToDownloads" -> {
                        val name = call.argument<String>("name") ?: "file"
                        val mime = call.argument<String>("mime") ?: "application/octet-stream"
                        val bytes = call.argument<ByteArray>("bytes") ?: ByteArray(0)
                        io.execute {
                            val ok = downloadEngine.saveFromVault(DownloadEngine.cleanName(name).ifEmpty { "file" }, mime, bytes.size.toLong()) {
                                it.write(bytes)
                            }
                            main.post { result.success(ok) }
                        }
                    }
                    "vaultMoveToPhone" -> {
                        val id = call.argument<String>("id") ?: ""
                        io.execute {
                            val ok = DownloadVault.get(this).moveToPhone(downloadEngine, id)
                            main.post { result.success(ok) }
                        }
                    }
                    "vaultRename" -> {
                        val id = call.argument<String>("id") ?: ""
                        val name = call.argument<String>("name") ?: ""
                        io.execute {
                            val ok = DownloadVault.get(this).rename(id, name)
                            main.post { result.success(ok) }
                        }
                    }
                    "vaultDelete" -> {
                        val id = call.argument<String>("id") ?: ""
                        io.execute {
                            DownloadVault.get(this).delete(id)
                            main.post { result.success(null) }
                        }
                    }
                    "vaultClose" -> io.execute {
                        DownloadVault.get(this).clearOpen()
                        main.post { result.success(null) }
                    }
                    "downloadFolder" -> result.success(downloadFolderName())
                    "pickDownloadFolder" -> pickDownloadFolder(result)
                    "clearDownloadFolder" -> {
                        // Only new downloads go to Downloads again. The
                        // folder's grant stays: files already saved there
                        // are still opened, shared and resumed through it.
                        downloadEngine.setFolder(null)
                        result.success(null)
                    }
                    "deleteDownload" -> {
                        downloads.delete(call.argument<String>("key") ?: "")
                        result.success(null)
                    }
                    "print" -> {
                        if (tab != null) printPage(tab, call.argument<String>("title"))
                        result.success(null)
                    }
                    "addShortcut" -> result.success(
                        addShortcut(
                            call.argument<String>("url") ?: "",
                            call.argument<String>("title") ?: "",
                            call.argument<ByteArray>("icon"),
                        ),
                    )
                    "pickFile" -> pickFile(call.argument<List<String>>("mimeTypes") ?: listOf("*/*"), result)
                    "scanQr" -> scanQr(result, call.argument<String>("prompt"))
                    "voiceAvailable" -> result.success(voiceIntent(null).resolveActivity(packageManager) != null)
                    "voiceSearch" -> voiceSearch(result, call.argument<String>("prompt"))
                    "autofillStatus" -> result.success(autofillStatus())
                    "openAutofillSettings" -> {
                        openAutofillSettings()
                        result.success(null)
                    }
                    "deviceName" -> result.success(deviceName())
                    "clearSiteData" -> {
                        SiteData.clear(call.argument<List<String>>("hosts") ?: emptyList()) {
                            main.post { result.success(null) }
                        }
                    }
                    "setUserRules" -> {
                        Blocker.setUserRules(
                            (call.argument<List<String>>("blocked") ?: emptyList()).map { it.lowercase() }.toSet(),
                            (call.argument<List<String>>("allowed") ?: emptyList()).map { it.lowercase() }.toSet(),
                            call.argument<String>("listsFile"),
                        )
                        result.success(null)
                    }
                    "extraListSize" -> result.success(Blocker.extraSize())
                    "privateDns" -> result.success(privateDns())
                    "openNetworkSettings" -> {
                        openNetworkSettings()
                        result.success(null)
                    }
                    "setWindowPrivacy" -> {
                        setWindowPrivacy(
                            call.argument<Boolean>("secure") ?: false,
                            call.argument<Boolean>("hideRecents") ?: false,
                        )
                        result.success(null)
                    }
                    "installedApps" -> result.success(
                        (call.argument<List<String>>("packages") ?: emptyList()).filter { isInstalled(it) },
                    )
                    "sendToApp" -> result.success(
                        sendToApp(
                            call.argument<String>("package") ?: "",
                            call.argument<String>("action") ?: "",
                            call.argument<String>("text"),
                            call.argument<String>("subject"),
                            call.argument<String>("phone"),
                        ),
                    )
                    "blockedHosts" -> result.success(tab?.blockedHosts() ?: emptyMap<String, Int>())
                    "authenticatorInstalled" -> result.success(authenticator() != null)
                    "fillCode" -> fillCode(tab, result)
                    "walletInstalled" -> result.success(wallet() != null)
                    "fillCard" -> fillCard(tab, result)
                    "selection" -> {
                        if (tab == null) result.success(null) else tab.selection { result.success(it) }
                    }
                    "pageLanguage" -> {
                        if (tab == null) result.success(null) else tab.pageLanguage { result.success(it) }
                    }
                    "translatePage" -> {
                        val dir = call.argument<String>("modelsDir")
                        val from = call.argument<String>("from")
                        val to = call.argument<String>("to")
                        if (tab == null || dir == null || from == null || to == null) {
                            result.success(false)
                        } else {
                            translator.modelsDir = java.io.File(dir)
                            result.success(tab.translatePage(translator, from, to))
                        }
                    }
                    "showOriginal" -> {
                        tab?.showOriginal()
                        result.success(null)
                    }
                    "translatorReset" -> {
                        translator.reset()
                        result.success(null)
                    }
                    "readAloudStart" -> {
                        // From a private tab: its title stays off the
                        // notification and the lock screen.
                        readAloudPrivate = call.argument<Boolean>("private") ?: false
                        readAloud.start(
                            call.argument<List<String>>("parts") ?: emptyList(),
                            call.argument<String>("title") ?: "",
                            call.argument<String>("language"),
                            call.argument<Double>("rate") ?: 1.0,
                            call.argument<Int>("from") ?: 0,
                        )
                        result.success(true)
                    }
                    "readAloudPause" -> { readAloud.pause(); result.success(null) }
                    "readAloudResume" -> { readAloud.resume(); result.success(null) }
                    "readAloudStop" -> { readAloud.stop(); result.success(null) }
                    "readAloudSkip" -> { readAloud.skip(call.argument<Int>("by") ?: 1); result.success(null) }
                    "readAloudRate" -> { readAloud.setRate(call.argument<Double>("rate") ?: 1.0); result.success(null) }
                    "setMedia" -> {
                        val keep = call.argument<Boolean>("backgroundPlay") ?: true
                        call.argument<Map<String, String>>("labels")?.let { MediaHub.labels = it }
                        if (keep != ZtTab.backgroundPlay) {
                            ZtTab.backgroundPlay = keep
                            for (t in tabs.values) t.refreshScripts()
                            if (!keep && MediaHub.now?.source == "web") MediaHub.set(this, null)
                        }
                        result.success(null)
                    }
                    "pictureInPicture" -> result.success(enterPip())
                    // ---- B42: browser identity (user agent) ----
                    "identityInfo" -> result.success(Identity.info(this))
                    "setIdentity" -> {
                        Identity.set(
                            this,
                            call.argument<Map<String, Any?>>("global"),
                            call.argument<Map<String, Any?>>("rules"),
                        )
                        for (t in tabs.values) t.identityChanged(t.id == currentTab)
                        result.success(null)
                    }
                    "setTabIdentity" -> {
                        tab?.setIdentity(Identity.target(this, call.argument<Map<String, Any?>>("identity")))
                        result.success(null)
                    }
                    "shuffleIdentity" -> {
                        Identity.shuffle()
                        for (t in tabs.values) t.identityChanged(t.id == currentTab)
                        result.success(null)
                    }
                    // ---- B41: user scripts ----
                    "setUserScripts" -> {
                        val list = (call.argument<List<Any?>>("scripts") ?: emptyList())
                            .filterIsInstance<Map<*, *>>()
                            .map { m -> m.entries.associate { it.key.toString() to it.value } }
                        UserScripts.set(this, list)
                        result.success(null)
                    }
                    "forgetUserScript" -> {
                        call.argument<String>("id")?.let { UserScripts.forget(this, it) }
                        result.success(null)
                    }
                    "clearUserScripts" -> {
                        UserScripts.clear(this)
                        result.success(null)
                    }
                    "scriptCommands" -> result.success(tab?.scriptCommands() ?: emptyList<Map<String, Any?>>())
                    "runScriptCommand" -> {
                        tab?.runScriptCommand(call.argument<String>("s") ?: "", call.argument<Int>("i") ?: 0)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("failed", e.message, null)
            }
        }
    }

    private fun sites(list: List<String>?): Set<String> =
        (list ?: emptyList()).map { Blocker.siteOf(it.lowercase()) }.toSet()

    private fun tabEvent(tabId: String, type: String, data: Map<String, Any?>) {
        channel?.invokeMethod("tabEvent", HashMap(data).apply {
            put("tabId", tabId)
            put("type", type)
        })
    }

    /** Another app or screen is on top: auto-lock waits for it. */
    private fun systemUi(open: Boolean) {
        channel?.invokeMethod("systemUi", open)
    }

    // ---- Platform view ----------------------------------------------------

    /** Shows an existing tab's WebView; disposing the view keeps the tab. */
    private inner class TabViewFactory : PlatformViewFactory(StandardMessageCodec.INSTANCE) {
        override fun create(context: Context, viewId: Int, args: Any?): PlatformView {
            val tabId = (args as? Map<*, *>)?.get("tabId") as? String
            val tab = tabId?.let { tabs[it] }
            val view: View = tab?.view?.also { (it.parent as? ViewGroup)?.removeView(it) }
                ?: View(context).apply { setBackgroundColor(Color.TRANSPARENT) }
            return object : PlatformView {
                override fun getView(): View = view
                override fun dispose() {
                    (view.parent as? ViewGroup)?.removeView(view)
                }
            }
        }
    }

    // ---- Memory -------------------------------------------------------------

    /**
     * Keeps at most [keep] normal tabs alive; the least recently used others
     * are unloaded, keeping their history, and reload when shown again.
     * Private tabs are never unloaded: that would lose them for good.
     */
    private fun unloadOldTabs(keep: Int) {
        if (fullscreenView != null) return
        val normal = tabs.values.filter { !it.isPrivate }
        val extra = normal.size - keep
        if (extra <= 0) return
        normal.filter { it.id != currentTab }
            .sortedBy { lastUsed[it.id] ?: 0L }
            .take(extra)
            .forEach { unload(it) }
    }

    private fun unload(tab: ZtTab) {
        try {
            savedStates[tab.id] = tab.saveState()
        } catch (e: Exception) {
            // Without history it still reloads its address.
        }
        tabs.remove(tab.id)
        tab.destroy()
        tabEvent(tab.id, "unloaded", emptyMap())
    }

    override fun onTrimMemory(level: Int) {
        super.onTrimMemory(level)
        @Suppress("DEPRECATION")
        val low = level == ComponentCallbacks2.TRIM_MEMORY_RUNNING_LOW ||
            level == ComponentCallbacks2.TRIM_MEMORY_RUNNING_CRITICAL ||
            level >= ComponentCallbacks2.TRIM_MEMORY_BACKGROUND
        if (low) unloadOldTabs(1)
    }

    // ---- Tab host ---------------------------------------------------------

    override fun showFileChooser(
        callback: ValueCallback<Array<Uri>>,
        params: WebChromeClient.FileChooserParams,
    ): Boolean {
        fileCallback?.onReceiveValue(null)
        fileCallback = callback
        return try {
            @Suppress("DEPRECATION")
            startActivityForResult(params.createIntent(), REQUEST_FILE)
            systemUi(true)
            true
        } catch (e: ActivityNotFoundException) {
            fileCallback = null
            false
        }
    }

    @Deprecated("Deprecated in Java")
    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        when (requestCode) {
            REQUEST_FILE -> {
                fileCallback?.onReceiveValue(WebChromeClient.FileChooserParams.parseResult(resultCode, data))
                fileCallback = null
                systemUi(false)
            }
            REQUEST_VAULT_IMPORT -> {
                systemUi(false)
                val result = waiting.remove(REQUEST_VAULT_IMPORT) ?: return
                val uris = ArrayList<Uri>()
                if (resultCode == RESULT_OK && data != null) {
                    data.clipData?.let { clip -> for (i in 0 until clip.itemCount) clip.getItemAt(i).uri?.let(uris::add) }
                    if (uris.isEmpty()) data.data?.let(uris::add)
                }
                if (uris.isEmpty()) {
                    result.success(mapOf("added" to 0, "kept" to 0))
                    return
                }
                val move = vaultImportMove
                io.execute {
                    val r = DownloadVault.get(this).addFromPhone(uris, move)
                    main.post { result.success(r) }
                }
            }
            REQUEST_FOLDER -> {
                systemUi(false)
                val result = waiting.remove(REQUEST_FOLDER) ?: return
                val tree = data?.data
                if (resultCode != RESULT_OK || tree == null) {
                    result.success(null)
                    return
                }
                try {
                    contentResolver.takePersistableUriPermission(
                        tree,
                        Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_GRANT_WRITE_URI_PERMISSION,
                    )
                    downloadEngine.setFolder(tree)
                    result.success(downloadFolderName())
                } catch (e: Exception) {
                    result.success(null)
                }
            }
            REQUEST_PICK -> {
                systemUi(false)
                val result = waiting.remove(REQUEST_PICK) ?: return
                val uri = data?.data
                if (resultCode != RESULT_OK || uri == null) {
                    result.success(null)
                    return
                }
                io.execute {
                    val bytes = try {
                        contentResolver.openInputStream(uri)?.use { input ->
                            val out = java.io.ByteArrayOutputStream()
                            val buf = ByteArray(64 * 1024)
                            var total = 0
                            while (true) {
                                val n = input.read(buf)
                                if (n < 0) break
                                total += n
                                if (total > MAX_PICKED_BYTES) throw IllegalStateException("too large")
                                out.write(buf, 0, n)
                            }
                            out.toByteArray()
                        }
                    } catch (e: Exception) {
                        null
                    }
                    main.post { result.success(bytes) }
                }
            }
            REQUEST_CODE -> {
                systemUi(false)
                val result = waiting.remove(REQUEST_CODE) ?: return
                val asked = codeRequest
                codeRequest = null
                codeAnswer(asked, resultCode, data) { result.success(it) }
            }
            REQUEST_CARD -> {
                systemUi(false)
                val result = waiting.remove(REQUEST_CARD) ?: return
                val asked = cardRequest
                cardRequest = null
                cardAnswer(asked, resultCode, data) { result.success(it) }
            }
            REQUEST_QR -> {
                systemUi(false)
                val text = IntentIntegrator.parseActivityResult(resultCode, data)?.contents
                waiting.remove(REQUEST_QR)?.success(text)
            }
            REQUEST_VOICE -> {
                systemUi(false)
                val text = if (resultCode == RESULT_OK) {
                    data?.getStringArrayListExtra(RecognizerIntent.EXTRA_RESULTS)?.firstOrNull()
                } else {
                    null
                }
                waiting.remove(REQUEST_VOICE)?.success(text)
            }
        }
    }

    override fun showFullscreen(view: View, onHidden: () -> Unit) {
        hideFullscreen()
        fullscreenView = view
        fullscreenHidden = onHidden
        (window.decorView as FrameLayout).addView(
            view,
            FrameLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT),
        )
        setSystemBars(visible = false)
        // Leaving the app with a video full screen shrinks it into a
        // picture-in-picture window (B26).
        updatePipParams(auto = true)
    }

    override fun hideFullscreen() {
        val v = fullscreenView ?: return
        fullscreenView = null
        (window.decorView as FrameLayout).removeView(v)
        setSystemBars(visible = true)
        updatePipParams(auto = false)
        fullscreenHidden?.invoke()
        fullscreenHidden = null
    }

    @Suppress("DEPRECATION")
    private fun setSystemBars(visible: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val c = window.insetsController ?: return
            if (visible) {
                c.show(WindowInsets.Type.systemBars())
            } else {
                c.hide(WindowInsets.Type.systemBars())
                c.systemBarsBehavior = WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            }
        } else {
            window.decorView.systemUiVisibility = if (visible) {
                View.SYSTEM_UI_FLAG_VISIBLE
            } else {
                View.SYSTEM_UI_FLAG_FULLSCREEN or View.SYSTEM_UI_FLAG_HIDE_NAVIGATION or
                    View.SYSTEM_UI_FLAG_IMMERSIVE_STICKY
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onBackPressed() {
        if (fullscreenView != null) {
            hideFullscreen()
            return
        }
        @Suppress("DEPRECATION")
        super.onBackPressed()
    }

    /** A download the page offered, until the person says save or cancel. */
    private class PendingDownload(
        val tabId: String,
        val private: Boolean,
        val name: String,
        val mime: String,
        val length: Long,
        val time: Long,
        /** http(s) */
        val url: String? = null,
        val cookie: String? = null,
        val referer: String? = null,
        val userAgent: String? = null,
        /** blob: */
        val blob: ZtTab.BlobStream? = null,
        /** data: */
        val bytes: ByteArray? = null,
    ) {
        fun release() {
            blob?.cancel()
        }
    }

    /**
     * The page offered a file: hold on to what's needed to download it and
     * ask Dart (B35), which shows the "Save this file?" sheet or, when the
     * person turned that off and nothing looks risky, starts it at once.
     */
    override fun download(tab: ZtTab, url: String, userAgent: String, disposition: String?, mime: String?, length: Long) {
        // Requests nobody answered (the tab went away) don't pile up.
        val now = System.currentTimeMillis()
        pendingDownloads.entries.removeAll { (_, p) ->
            (now - p.time > PENDING_DOWNLOAD_MS).also { old -> if (old) p.release() }
        }
        val pageUrl = tab.webView.url
        val pending: PendingDownload = when {
            url.startsWith("data:") -> {
                val head = url.substring(0, minOf(url.length, 200))
                val type = head.removePrefix("data:").substringBefore(',').substringBefore(';').ifEmpty { "text/plain" }
                val bytes = try { Downloads.decodeDataUrl(url) } catch (e: Exception) { null }
                if (bytes == null || bytes.size > MAX_INLINE_BYTES) {
                    tabEvent(tab.id, "download", mapOf("started" to false))
                    return
                }
                val name = Downloads.withExtension(URLUtil.guessFileName(head, disposition, type), type)
                PendingDownload(tab.id, tab.isPrivate, name, type, bytes.size.toLong(), now, bytes = bytes)
            }
            url.startsWith("blob:") -> {
                val blob = tab.holdBlob(url)
                if (blob == null) {
                    tabEvent(tab.id, "download", mapOf("started" to false))
                    return
                }
                val type = mime?.takeIf { it.isNotBlank() } ?: "application/octet-stream"
                val name = Downloads.withExtension(URLUtil.guessFileName(url, disposition, mime), mime)
                PendingDownload(tab.id, tab.isPrivate, name, type, length, now, blob = blob)
            }
            url.startsWith("http://") || url.startsWith("https://") -> {
                val name = Downloads.withExtension(URLUtil.guessFileName(url, disposition, mime), mime)
                PendingDownload(
                    tab.id, tab.isPrivate, name,
                    mime?.takeIf { it.isNotBlank() } ?: "application/octet-stream",
                    length, now,
                    url = url,
                    // Each tab's own cookies: a private tab's come from its
                    // profile, never from normal tabs.
                    cookie = cookieManagerFor(tab).getCookie(url),
                    referer = refererFor(pageUrl, url),
                    userAgent = userAgent,
                )
            }
            else -> {
                tabEvent(tab.id, "download", mapOf("started" to false))
                return
            }
        }
        val id = nextDownloadRequest++
        pendingDownloads[id] = pending
        tabEvent(
            tab.id, "downloadRequest",
            mapOf(
                "requestId" to id,
                "name" to pending.name,
                "mime" to pending.mime,
                "size" to pending.length,
                "url" to (pending.url ?: url.substringBefore(',').take(64)),
                "pageUrl" to pageUrl,
                "private" to tab.isPrivate,
                "dangerousSite" to (
                    SafeBrowsing.check(pending.url?.let { Uri.parse(it).host }) != null ||
                        SafeBrowsing.check(pageUrl?.let { Uri.parse(it).host }) != null
                    ),
            ),
        )
    }

    /**
     * Starts a download the person said yes to (B35), under [name] (they
     * may have renamed it). From a private tab, [keepPrivate] keeps it in
     * the private vault (B33) instead of the phone's Downloads.
     * Returns its key, or null when it can't be started any more.
     */
    private fun startDownload(requestId: Int, name: String?, keepPrivate: Boolean, openWhenDone: Boolean): String? {
        val p = pendingDownloads.remove(requestId) ?: return null
        val finalName = Downloads.withExtension(DownloadEngine.cleanName(name?.takeIf { it.isNotBlank() } ?: p.name), p.mime)
        val private = p.private && keepPrivate
        val job = when {
            p.url != null -> downloadEngine.startHttp(
                url = p.url,
                name = finalName,
                mime = p.mime,
                private = private,
                cookie = p.cookie,
                referer = p.referer,
                userAgent = p.userAgent,
                totalHint = p.length,
                openWhenDone = openWhenDone,
            )
            p.blob != null -> downloadEngine.startInline(finalName, p.mime, private, p.blob, openWhenDone, maxOf(p.length, p.blob.size))
            p.bytes != null -> downloadEngine.startInline(finalName, p.mime, private, BytesSource(p.bytes), openWhenDone, p.bytes.size.toLong())
            else -> null
        }
        return job?.key
    }

    /** A data: download's bytes, handed over in one piece. */
    private class BytesSource(private var bytes: ByteArray?) : DownloadEngine.ChunkSource {
        override fun next(): ByteArray? = bytes.also { bytes = null }
        override fun cancel() {
            bytes = null
        }
    }

    /** Resumes with fresh cookies, from the same kind of tab only. */
    private fun resumeDownload(key: String) {
        val job = downloadEngine.job(key) ?: return
        val url = job.url ?: return
        val cookie = if (job.private) {
            tabs.values.firstOrNull { it.isPrivate }?.let { cookieManagerFor(it).getCookie(url) }
        } else {
            CookieManager.getInstance().getCookie(url)
        }
        downloadEngine.resume(key, cookie)
    }

    private fun onDownloadFinished(job: DownloadEngine.Job) {
        channel?.invokeMethod(
            "downloadEvent",
            mapOf(
                "key" to job.key,
                "name" to job.name,
                "status" to job.status,
                "private" to job.private,
                "error" to job.error,
                "openWhenDone" to job.openWhenDone,
            ),
        )
    }

    /** The last private tab is gone: so are private downloads (B33). */
    private fun endPrivateDownloadsIfUnused() {
        if (tabs.values.any { it.isPrivate }) return
        if (downloadEngine.hasPrivate()) downloadEngine.endPrivateSession()
        pendingDownloads.entries.removeAll { (_, p) -> p.private.also { if (it) p.release() } }
    }

    private fun cookieManagerFor(tab: ZtTab): CookieManager =
        if (tab.isPrivate && ZtTab.privateProfileSupported()) {
            WebViewCompat.getProfile(tab.webView).cookieManager
        } else {
            CookieManager.getInstance()
        }

    override fun onCrashed(tab: ZtTab) {
        tabs.remove(tab.id)
        tab.destroy()
        tabEvent(tab.id, "crashed", emptyMap())
    }

    // ---- Site permissions ---------------------------------------------------

    override fun askPermission(tab: ZtTab, origin: String, kinds: List<String>, answer: (Set<String>) -> Unit) {
        val id = nextAsk++
        asks[id] = kinds to answer
        tabEvent(
            tab.id,
            "permission",
            mapOf("requestId" to id, "origin" to origin, "kinds" to kinds, "private" to tab.isPrivate),
        )
    }

    /** The user's answer; Android's own permission is asked next if needed. */
    private fun answerPermission(requestId: Int, allowed: Set<String>) {
        val (kinds, answer) = asks.remove(requestId) ?: return
        val wanted = kinds.filter { it in allowed }.toSet()
        val missing = wanted.flatMap { androidPermissions(it) }
            .filter { checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED }
        if (wanted.isEmpty() || missing.isEmpty() || runtimeAsk != null) {
            answer(wanted.filter { hasAndroidPermission(it) }.toSet())
            return
        }
        runtimeAsk = wanted to answer
        systemUi(true)
        requestPermissions(missing.distinct().toTypedArray(), REQUEST_PERMISSIONS)
    }

    @Deprecated("Deprecated in Java")
    @Suppress("DEPRECATION")
    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != REQUEST_PERMISSIONS) return
        systemUi(false)
        val (wanted, answer) = runtimeAsk ?: return
        runtimeAsk = null
        answer(wanted.filter { hasAndroidPermission(it) }.toSet())
    }

    private fun androidPermissions(kind: String): List<String> = when (kind) {
        "camera" -> listOf(Manifest.permission.CAMERA)
        "microphone" -> listOf(Manifest.permission.RECORD_AUDIO)
        "location" -> listOf(Manifest.permission.ACCESS_FINE_LOCATION, Manifest.permission.ACCESS_COARSE_LOCATION)
        else -> emptyList()
    }

    private fun hasAndroidPermission(kind: String): Boolean {
        val needed = androidPermissions(kind)
        if (needed.isEmpty()) return false
        // Location: approximate is enough.
        return if (kind == "location") {
            needed.any { checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }
        } else {
            needed.all { checkSelfPermission(it) == PackageManager.PERMISSION_GRANTED }
        }
    }

    // ---- Print, shortcuts, files, QR, voice, autofill -------------------------

    private fun printPage(tab: ZtTab, title: String?) {
        val name = title?.takeIf { it.isNotBlank() } ?: "Web page"
        val manager = getSystemService(PrintManager::class.java) ?: return
        val adapter = TrackedPrintAdapter(tab.webView.createPrintDocumentAdapter(name)) { systemUi(false) }
        systemUi(true)
        manager.print(name, adapter, PrintAttributes.Builder().build())
    }

    /** Pins a home screen shortcut that opens [url] in ZT Browser. */
    private fun addShortcut(url: String, title: String, iconPng: ByteArray?): Boolean {
        val manager = getSystemService(ShortcutManager::class.java) ?: return false
        if (!manager.isRequestPinShortcutSupported) return false
        val label = title.ifBlank { Uri.parse(url).host ?: url }
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).setClass(this, MainActivity::class.java)
        val digest = MessageDigest.getInstance("SHA-256").digest(url.toByteArray())
        val id = "site-" + digest.take(12).joinToString("") { "%02x".format(it) }
        val info = ShortcutInfo.Builder(this, id)
            .setShortLabel(label.take(24))
            .setLongLabel(label.take(48))
            .setIcon(Icon.createWithAdaptiveBitmap(shortcutIcon(iconPng, label)))
            .setIntent(intent)
            .build()
        return manager.requestPinShortcut(info, null)
    }

    /** The site's icon on a light background, or its first letter. */
    private fun shortcutIcon(png: ByteArray?, label: String): Bitmap {
        val size = 216 // 108 dp at 2x: an adaptive icon's full canvas.
        val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        canvas.drawColor(Color.rgb(0xF5, 0xF5, 0xF4))
        val favicon = png?.let { BitmapFactory.decodeByteArray(it, 0, it.size) }
        if (favicon != null) {
            val inner = 88
            val left = (size - inner) / 2
            canvas.drawBitmap(
                favicon,
                null,
                Rect(left, left, left + inner, left + inner),
                Paint(Paint.FILTER_BITMAP_FLAG),
            )
        } else {
            val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.rgb(0xF9, 0x73, 0x16)
                textSize = 96f
                textAlign = Paint.Align.CENTER
                isFakeBoldText = true
            }
            val letter = label.trim().firstOrNull()?.uppercase() ?: "?"
            canvas.drawText(letter, size / 2f, size / 2f - (paint.descent() + paint.ascent()) / 2, paint)
        }
        return bmp
    }

    /** B38: the person picks a folder (SD card too) for new downloads. */
    private fun pickDownloadFolder(result: MethodChannel.Result) {
        waiting.remove(REQUEST_FOLDER)?.success(null)
        try {
            waiting[REQUEST_FOLDER] = result
            @Suppress("DEPRECATION")
            startActivityForResult(Intent(Intent.ACTION_OPEN_DOCUMENT_TREE), REQUEST_FOLDER)
            systemUi(true)
        } catch (e: ActivityNotFoundException) {
            waiting.remove(REQUEST_FOLDER)
            result.success(null)
        }
    }

    /** The picked folder's name, or null for the phone's Downloads. */
    private fun downloadFolderName(): String? {
        val tree = downloadEngine.folder ?: return null
        return try {
            val doc = android.provider.DocumentsContract.buildDocumentUriUsingTree(
                tree, android.provider.DocumentsContract.getTreeDocumentId(tree),
            )
            contentResolver.query(doc, arrayOf(android.provider.OpenableColumns.DISPLAY_NAME), null, null, null)?.use { c ->
                if (c.moveToFirst()) c.getString(0) else null
            } ?: tree.lastPathSegment
        } catch (e: Exception) {
            tree.lastPathSegment
        }
    }

    private fun pickFile(mimeTypes: List<String>, result: MethodChannel.Result) {
        waiting.remove(REQUEST_PICK)?.success(null)
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT)
            .addCategory(Intent.CATEGORY_OPENABLE)
            .setType(if (mimeTypes.size == 1) mimeTypes[0] else "*/*")
        if (mimeTypes.size > 1) intent.putExtra(Intent.EXTRA_MIME_TYPES, mimeTypes.toTypedArray())
        try {
            waiting[REQUEST_PICK] = result
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQUEST_PICK)
            systemUi(true)
        } catch (e: ActivityNotFoundException) {
            waiting.remove(REQUEST_PICK)
            result.success(null)
        }
    }

    private fun scanQr(result: MethodChannel.Result, prompt: String?) {
        waiting.remove(REQUEST_QR)?.success(null)
        waiting[REQUEST_QR] = result
        systemUi(true)
        IntentIntegrator(this)
            .setDesiredBarcodeFormats(IntentIntegrator.QR_CODE)
            .setPrompt(prompt ?: "Point at a QR code")
            .setBeepEnabled(false)
            .setOrientationLocked(false)
            .setRequestCode(REQUEST_QR)
            .initiateScan()
    }

    // ---- Fill code (one-time codes from ZT Authenticator) ------------------

    /** The tab and site a code was asked for, while ZT Authenticator is open. */
    private var codeRequest: Pair<String, String>? = null

    private fun codeIntent(): Intent = Intent(CODE_ACTION).addCategory(CODE_CATEGORY)

    /**
     * The app that hands out codes, only when it is a Zero-Trust app (signed
     * with this app's key, as ZT Authenticator checks the other way round).
     * Anything else that claims the action never sees which site is open.
     */
    private fun authenticator(): String? {
        @Suppress("DEPRECATION")
        val found = packageManager.queryIntentActivities(codeIntent(), 0)
        return found.map { it.activityInfo.packageName }.distinct().firstOrNull { pkg ->
            pkg != packageName && try {
                packageManager.checkSignatures(packageName, pkg) == PackageManager.SIGNATURE_MATCH
            } catch (e: Exception) {
                false
            }
        }
    }

    /**
     * Opens ZT Authenticator for the code of the site in [tab]. It must be
     * opened for an answer: that is how it knows which app is asking. The
     * code goes straight into the page and never to the Dart side.
     */
    private fun fillCode(tab: ZtTab?, result: MethodChannel.Result) {
        val host = tab?.currentHost
        if (tab == null || host.isNullOrEmpty()) {
            result.success("unavailable")
            return
        }
        val app = authenticator()
        if (app == null) {
            result.success("missing")
            return
        }
        waiting.remove(REQUEST_CODE)?.success("canceled")
        val intent = codeIntent()
            .setPackage(app)
            .putExtra(EXTRA_FOR_PACKAGE, packageName)
            .putExtra(EXTRA_FOR_DOMAIN, host)
        try {
            waiting[REQUEST_CODE] = result
            codeRequest = tab.id to host
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQUEST_CODE)
            systemUi(true)
        } catch (e: ActivityNotFoundException) {
            waiting.remove(REQUEST_CODE)
            codeRequest = null
            result.success("missing")
        }
    }

    /** What came back from ZT Authenticator, filled into the page if it can be. */
    private fun codeAnswer(asked: Pair<String, String>?, resultCode: Int, data: Intent?, done: (String) -> Unit) {
        val raw = if (resultCode == RESULT_OK) data?.getStringExtra(EXTRA_TEXT) else null
        if (asked == null || raw == null) {
            done("canceled")
            return
        }
        val code = raw.filterNot { it.isWhitespace() }
        if (!CODE_PATTERN.matches(code)) {
            done("invalid")
            return
        }
        val until = data?.getLongExtra(EXTRA_VALID_UNTIL, 0L) ?: 0L
        if (until > 0L && until <= System.currentTimeMillis()) {
            done("expired")
            return
        }
        val tab = tabs[asked.first]
        if (tab == null || tab.currentHost != asked.second) {
            done("moved")
            return
        }
        tab.fillCode(code, asked.second) { filled -> done(if (filled) "filled" else "noField") }
    }

    // ---- Fill card (payment cards from ZT Wallet) ---------------------------

    /** The tab and site a card was asked for, while ZT Wallet is open. */
    private var cardRequest: Pair<String, String>? = null

    private fun cardIntent(): Intent = Intent(CODE_ACTION).addCategory(CARD_CATEGORY)

    /**
     * ZT Wallet, only when it is a Zero-Trust app (signed with this app's
     * key, as ZT Wallet checks the other way round): nothing else that
     * claims the action is ever asked for a card.
     */
    private fun wallet(): String? {
        @Suppress("DEPRECATION")
        val found = packageManager.queryIntentActivities(cardIntent(), 0)
        return found.map { it.activityInfo.packageName }.distinct().firstOrNull { pkg ->
            pkg != packageName && try {
                packageManager.checkSignatures(packageName, pkg) == PackageManager.SIGNATURE_MATCH
            } catch (e: Exception) {
                false
            }
        }
    }

    /**
     * Opens ZT Wallet to pick a payment card for the https page in [tab].
     * The card goes straight into the page and never to the Dart side.
     */
    private fun fillCard(tab: ZtTab?, result: MethodChannel.Result) {
        val host = tab?.currentHost
        if (tab == null || host.isNullOrEmpty()) {
            result.success("unavailable")
            return
        }
        if (!tab.secureNow) {
            result.success("insecure")
            return
        }
        val app = wallet()
        if (app == null) {
            result.success("missing")
            return
        }
        waiting.remove(REQUEST_CARD)?.success("canceled")
        val intent = cardIntent()
            .setPackage(app)
            .putExtra(EXTRA_CARD_FIELD, "all")
            .putExtra(EXTRA_FOR_PACKAGE, packageName)
            .putExtra(EXTRA_FOR_DOMAIN, host)
        try {
            waiting[REQUEST_CARD] = result
            cardRequest = tab.id to host
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQUEST_CARD)
            systemUi(true)
        } catch (e: ActivityNotFoundException) {
            waiting.remove(REQUEST_CARD)
            cardRequest = null
            result.success("missing")
        }
    }

    /** What came back from ZT Wallet, checked and filled into the page if it can be. */
    private fun cardAnswer(asked: Pair<String, String>?, resultCode: Int, data: Intent?, done: (String) -> Unit) {
        if (asked == null || resultCode != RESULT_OK || data == null) {
            done("canceled")
            return
        }
        val card = cardOf(data)
        if (card == null) {
            done("invalid")
            return
        }
        val tab = tabs[asked.first]
        if (tab == null || tab.currentHost != asked.second) {
            done("moved")
            return
        }
        tab.fillCard(card, asked.second) { filled -> done(if (filled) "filled" else "noField") }
    }

    private fun voiceIntent(prompt: String?): Intent = Intent(RecognizerIntent.ACTION_RECOGNIZE_SPEECH)
        .putExtra(RecognizerIntent.EXTRA_LANGUAGE_MODEL, RecognizerIntent.LANGUAGE_MODEL_WEB_SEARCH)
        .putExtra(RecognizerIntent.EXTRA_PREFER_OFFLINE, true)
        .putExtra(RecognizerIntent.EXTRA_PROMPT, prompt ?: "Search or say an address")

    private fun voiceSearch(result: MethodChannel.Result, prompt: String?) {
        waiting.remove(REQUEST_VOICE)?.success(null)
        try {
            waiting[REQUEST_VOICE] = result
            @Suppress("DEPRECATION")
            startActivityForResult(voiceIntent(prompt), REQUEST_VOICE)
            systemUi(true)
        } catch (e: ActivityNotFoundException) {
            waiting.remove(REQUEST_VOICE)
            result.success(null)
        }
    }

    /** Which password manager fills forms (Android autofill), if any. */
    private fun autofillStatus(): Map<String, Any?> {
        val manager = getSystemService(AutofillManager::class.java)
        val supported = manager?.isAutofillSupported == true
        val component = if (supported && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            manager?.autofillServiceComponentName
        } else {
            null
        }
        val label = component?.let {
            try {
                packageManager.getApplicationInfo(it.packageName, 0).loadLabel(packageManager).toString()
            } catch (e: Exception) {
                it.packageName
            }
        }
        return mapOf("supported" to supported, "enabled" to (manager?.isEnabled == true), "service" to label)
    }

    private fun openAutofillSettings() {
        // Android 14+: "Passwords, passkeys & accounts"; earlier, the
        // general settings (the autofill choice is under System there).
        val candidates = listOf(
            Intent("android.settings.CREDENTIAL_PROVIDER"),
            Intent(Settings.ACTION_SETTINGS),
        )
        for (intent in candidates) {
            try {
                startActivity(intent)
                return
            } catch (e: ActivityNotFoundException) {
                // Try the next one.
            }
        }
    }

    // ---- Media: notification, background play, picture-in-picture (B26, B27) ----

    override fun mediaChanged(tab: ZtTab, playing: Boolean, title: String?) {
        val now = MediaHub.now
        if (title == null) {
            if (now?.source == "web" && now.tabId == tab.id) MediaHub.set(this, null)
            return
        }
        if (!ZtTab.backgroundPlay) return
        if (playing) {
            if (readAloud.isSpeaking) readAloud.pause()
            val site = Uri.parse(tab.webView.url ?: "").host?.removePrefix("www.") ?: ""
            MediaHub.set(this, MediaHub.Now("web", tab.id, title, site, true, tab.isPrivate))
        } else if (now?.source == "web" && now.tabId == tab.id) {
            MediaHub.set(this, now.copy(playing = false))
        }
    }

    private fun onReadAloud(state: Map<String, Any?>) {
        channel?.invokeMethod("readAloud", state)
        val now = MediaHub.now
        when (state["status"]) {
            "speaking" -> {
                for (t in tabs.values) if (t.mediaPlaying) t.mediaControl("pause")
                MediaHub.set(this, MediaHub.Now("speech", null, readAloud.currentTitle, "", true, readAloudPrivate))
            }
            "paused" -> if (now?.source == "speech") MediaHub.set(this, now.copy(playing = false))
            else -> if (now?.source == "speech") MediaHub.set(this, null)
        }
    }

    /** Play, pause or stop from the notification or the lock screen. */
    private fun mediaControl(command: String) {
        main.post {
            val now = MediaHub.now ?: return@post
            if (now.source == "speech") {
                when (command) {
                    "play" -> readAloud.resume()
                    "pause" -> readAloud.pause()
                    else -> readAloud.stop()
                }
                return@post
            }
            val tab = now.tabId?.let { tabs[it] }
            when (command) {
                "play", "pause" -> tab?.mediaControl(command)
                else -> {
                    tab?.mediaControl("pause")
                    MediaHub.set(this, null)
                }
            }
        }
    }

    override fun onStop() {
        super.onStop()
        channel?.invokeMethod("appHidden", null)
        // Background play off: what plays stops when the app leaves.
        if (!ZtTab.backgroundPlay && !isInPictureInPictureMode) {
            for (t in tabs.values) if (t.mediaPlaying) t.mediaControl("pause")
        }
    }

    private fun pipParams(auto: Boolean): PictureInPictureParams {
        val b = PictureInPictureParams.Builder().setAspectRatio(Rational(16, 9))
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) b.setAutoEnterEnabled(auto)
        return b.build()
    }

    private fun updatePipParams(auto: Boolean) {
        if (!packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)) return
        try {
            setPictureInPictureParams(pipParams(auto))
        } catch (e: Exception) {
            // Not supported on this device.
        }
    }

    /** The full-screen video, now in a small window; false when none. */
    private fun enterPip(): Boolean {
        if (fullscreenView == null) return false
        if (!packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)) return false
        return try {
            enterPictureInPictureMode(pipParams(auto = true))
        } catch (e: Exception) {
            false
        }
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        // Android 12+ enters by itself (auto-enter); older ones here.
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S && fullscreenView != null) enterPip()
    }

    // ---- Private tabs: screenshots and recent apps (B29) ----------------

    private fun setWindowPrivacy(secure: Boolean, hideRecents: Boolean) {
        val blank = secure || (hideRecents && Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU)
        if (blank) {
            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else if (!ZtScreenGuard.isOn(this)) {
            // Leaving a private tab only lifts the flag when the person has
            // not asked for screenshots to be blocked in the whole app
            // (Settings > Security > Allow screenshots, off).
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) setRecentsScreenshotEnabled(!hideRecents)
    }

    // ---- Encrypted DNS (B17) ---------------------------------------------

    /** Android's Private DNS on the current network. */
    private fun privateDns(): Map<String, Any?> {
        val cm = getSystemService(ConnectivityManager::class.java)
        val props = try {
            cm?.getLinkProperties(cm.activeNetwork)
        } catch (e: Exception) {
            null
        }
        val mode = try {
            Settings.Global.getString(contentResolver, "private_dns_mode")
        } catch (e: Exception) {
            null
        }
        return mapOf(
            "active" to (props?.isPrivateDnsActive == true),
            "server" to props?.privateDnsServerName,
            "mode" to mode,
            "online" to (props != null),
        )
    }

    private fun openNetworkSettings() {
        for (intent in listOf(Intent(Settings.ACTION_WIRELESS_SETTINGS), Intent(Settings.ACTION_SETTINGS))) {
            try {
                startActivity(intent)
                return
            } catch (e: ActivityNotFoundException) {
                // Try the next one.
            }
        }
    }

    // ---- The other ZT apps (B25) and this device --------------------------

    private fun deviceName(): String {
        val model = Build.MODEL ?: ""
        val maker = Build.MANUFACTURER ?: ""
        val name = if (model.startsWith(maker, ignoreCase = true)) model else "$maker $model"
        return name.trim().replaceFirstChar { it.uppercase() }.ifEmpty { "Android phone" }
    }

    private fun isInstalled(pkg: String): Boolean = try {
        packageManager.getPackageInfo(pkg, 0)
        true
    } catch (e: PackageManager.NameNotFoundException) {
        false
    }

    /**
     * Hands text or a number to another ZT app, on the phone only:
     * "send" (shared text, ZT Notes or ZT Tasks), "dial" (ZT Phone's
     * dialer) or "contact" (a new contact in ZT Contacts).
     */
    private fun sendToApp(pkg: String, action: String, text: String?, subject: String?, phone: String?): Boolean {
        val intent = when (action) {
            "send" -> Intent(Intent.ACTION_SEND).setType("text/plain").apply {
                putExtra(Intent.EXTRA_TEXT, text ?: "")
                if (subject != null) putExtra(Intent.EXTRA_SUBJECT, subject)
            }
            "dial" -> Intent(Intent.ACTION_DIAL, Uri.fromParts("tel", phone ?: "", null))
            "contact" -> Intent(ContactsContract.Intents.Insert.ACTION)
                .setType(ContactsContract.RawContacts.CONTENT_TYPE)
                .putExtra(ContactsContract.Intents.Insert.PHONE, phone ?: "")
            else -> return false
        }
        intent.setPackage(pkg)
        return try {
            startActivity(intent)
            true
        } catch (e: ActivityNotFoundException) {
            false
        }
    }

    // ---- Engine ----------------------------------------------------------

    private fun deletePrivateProfileIfUnused() {
        if (tabs.values.any { it.isPrivate }) return
        // B42: the next private session gets new random identities.
        Identity.forgetPrivate()
        if (!ZtTab.privateProfileSupported()) return
        try {
            val store = ProfileStore.getInstance()
            if (store.getProfile(ZtTab.PRIVATE_PROFILE) != null) {
                store.deleteProfile(ZtTab.PRIVATE_PROFILE)
            }
        } catch (e: Exception) {
            // Still in use by a WebView being torn down; removed next start.
        }
    }

    /** Cookies, site storage and cache of normal tabs, and unloaded tabs' history. */
    /**
     * W13: the Fire widget was tapped. What needs no unlock goes now:
     * cookies, site data, the cache and private downloads. Dart closes the
     * tabs and deletes recent history once the app is unlocked.
     */
    private fun fireNow() {
        try {
            clearBrowsingData()
            downloadEngine.endPrivateSession()
        } catch (e: Exception) {
            android.util.Log.e("ZtBrowser", "Fire widget", e)
        }
    }

    private fun clearBrowsingData() {
        CookieManager.getInstance().removeAllCookies(null)
        CookieManager.getInstance().flush()
        WebStorage.getInstance().deleteAllData()
        savedStates.clear()
        val anyTab = tabs.values.firstOrNull { !it.isPrivate }?.webView
        if (anyTab != null) {
            anyTab.clearCache(true)
        } else {
            WebView(this).apply {
                clearCache(true)
                destroy()
            }
        }
    }

    /**
     * Opens mailto:, tel:, intent:// and other app links after the user
     * agreed. Returns a web fallback URL to load instead, if the app is
     * missing and the link has one.
     */
    private fun openExternal(url: String): String? {
        val intent = try {
            if (url.startsWith("intent:")) Intent.parseUri(url, Intent.URI_INTENT_SCHEME) else Intent(Intent.ACTION_VIEW, Uri.parse(url))
        } catch (e: Exception) {
            return null
        }
        // A web page must not reach a specific non-exported component.
        intent.addCategory(Intent.CATEGORY_BROWSABLE)
        intent.component = null
        intent.selector = null
        return try {
            startActivity(intent)
            null
        } catch (e: ActivityNotFoundException) {
            intent.getStringExtra("browser_fallback_url")
        }
    }

    private fun isDefaultBrowser(): Boolean {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            return getSystemService(RoleManager::class.java)?.isRoleHeld(RoleManager.ROLE_BROWSER) == true
        }
        return false
    }

    private fun openDefaultBrowserSettings() {
        val roles = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) getSystemService(RoleManager::class.java) else null
        if (roles != null && roles.isRoleAvailable(RoleManager.ROLE_BROWSER) && !roles.isRoleHeld(RoleManager.ROLE_BROWSER)) {
            @Suppress("DEPRECATION")
            startActivityForResult(roles.createRequestRoleIntent(RoleManager.ROLE_BROWSER), REQUEST_ROLE)
            return
        }
        startActivity(Intent(Settings.ACTION_MANAGE_DEFAULT_APPS_SETTINGS))
    }

    override fun onDestroy() {
        readAloud.shutdown()
        translator.stop()
        MediaHub.control = null
        for (t in tabs.values) t.destroy()
        tabs.clear()
        MediaHub.set(this, null)
        deletePrivateProfileIfUnused()
        // Private tabs closed with the app: their downloads go too. Normal
        // downloads keep going in the background.
        endPrivateDownloadsIfUnused()
        downloadEngine.onFinished.remove(downloadFinished)
        for (p in pendingDownloads.values) p.release()
        pendingDownloads.clear()
        Blocker.onLoaded = null
        super.onDestroy()
    }

    companion object {
        private const val REQUEST_FILE = 4101
        private const val REQUEST_ROLE = 4102
        private const val REQUEST_PERMISSIONS = 4103
        private const val REQUEST_PICK = 4104
        private const val REQUEST_QR = 4105
        private const val REQUEST_VOICE = 4106
        private const val REQUEST_FOLDER = 4107
        private const val REQUEST_VAULT_IMPORT = 4108
        private const val REQUEST_CODE = 4109
        private const val REQUEST_CARD = 4110

        /** ZT Authenticator's code picker (its CodePick.kt). */
        private const val CODE_ACTION = "bz.zerotrust.action.PICK_TEXT"
        private const val CODE_CATEGORY = "bz.zerotrust.category.ONE_TIME_CODE"
        private const val EXTRA_FOR_PACKAGE = "bz.zerotrust.extra.FOR_PACKAGE"
        private const val EXTRA_FOR_DOMAIN = "bz.zerotrust.extra.FOR_DOMAIN"
        private const val EXTRA_TEXT = "bz.zerotrust.extra.TEXT"
        private const val EXTRA_VALID_UNTIL = "bz.zerotrust.extra.VALID_UNTIL"

        /** ZT Wallet's card picker (its TextPick.kt). */
        private const val CARD_CATEGORY = "bz.zerotrust.category.CARD"
        private const val EXTRA_CARD_FIELD = "bz.zerotrust.extra.CARD_FIELD"
        private const val EXTRA_CARD = "bz.zerotrust.extra.CARD_"

        private val CARD_NUMBER = Regex("^[0-9]{12,19}$")
        private val CARD_MONTH = Regex("^(0[1-9]|1[0-2])$")
        private val CARD_YEAR = Regex("^20[0-9]{2}$")
        private val CARD_CVV = Regex("^[0-9]{3,4}$")

        /**
         * The card in ZT Wallet's answer, each detail checked so nothing a
         * page could run gets in: the number (digits, Luhn-valid) is
         * needed, the rest is left out when it doesn't look right.
         */
        internal fun cardOf(data: Intent): Map<String, String>? {
            fun get(key: String) = data.getStringExtra(EXTRA_CARD + key)?.trim()
            val number = get("NUMBER")?.filter { it.isDigit() } ?: return null
            if (!CARD_NUMBER.matches(number) || !luhn(number)) return null
            val out = linkedMapOf("number" to number)
            val month = get("EXPIRY_MONTH")?.padStart(2, '0')
            val year = get("EXPIRY_YEAR")
            if (month != null && year != null && CARD_MONTH.matches(month) && CARD_YEAR.matches(year)) {
                out["month"] = month
                out["year"] = year
            }
            get("NAME")?.let { cardName(it) }?.let { out["name"] = it }
            get("CVV")?.takeIf { CARD_CVV.matches(it) }?.let { out["csc"] = it }
            return out
        }

        /** A cardholder name: letters, spaces and . ' - only, up to 60. */
        internal fun cardName(raw: String): String? {
            val name = raw.filter { it.isLetter() || it == ' ' || it == '.' || it == '\'' || it == '-' }
                .replace(Regex(" +"), " ").trim().take(60)
            return name.ifEmpty { null }
        }

        internal fun luhn(number: String): Boolean {
            var sum = 0
            var double = false
            for (i in number.indices.reversed()) {
                var d = number[i] - '0'
                if (double) {
                    d *= 2
                    if (d > 9) d -= 9
                }
                sum += d
                double = !double
            }
            return sum % 10 == 0
        }

        /** A one-time code: 4 to 12 letters or digits, nothing a page could run. */
        private val CODE_PATTERN = Regex("^[A-Za-z0-9]{4,12}$")

        /** Normal tabs kept loaded; older ones unload until shown again. */
        private const val MAX_LIVE_TABS = 5
        private const val MAX_PICKED_BYTES = 20 * 1024 * 1024

        /** data: downloads come whole in the address, so they're capped. */
        const val MAX_INLINE_BYTES = 50L * 1024 * 1024

        /** An unanswered "Save this file?" is forgotten after this long. */
        private const val PENDING_DOWNLOAD_MS = 30L * 60 * 1000

        /**
         * The Referer a browser sends by default (strict-origin-when-cross-
         * origin): the page itself on the same site, only its origin on
         * another site, nothing from https to http.
         */
        fun refererFor(pageUrl: String?, target: String): String? {
            if (pageUrl == null) return null
            val page = try { Uri.parse(pageUrl) } catch (e: Exception) { return null }
            val to = try { Uri.parse(target) } catch (e: Exception) { return null }
            if (page.scheme != "http" && page.scheme != "https") return null
            if (page.scheme == "https" && to.scheme == "http") return null
            val sameOrigin = page.scheme == to.scheme && page.host == to.host && page.port == to.port
            return if (sameOrigin) {
                pageUrl.substringBefore('#')
            } else {
                "${page.scheme}://${page.encodedAuthority?.substringAfter('@')}/"
            }
        }
    }
}
