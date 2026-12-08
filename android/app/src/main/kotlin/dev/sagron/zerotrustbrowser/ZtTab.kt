package dev.sagron.zerotrustbrowser

import android.annotation.SuppressLint
import android.app.Activity
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.graphics.Bitmap
import android.net.Uri
import android.net.http.SslError
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.Message
import android.view.View
import android.view.ViewGroup
import android.webkit.CookieManager
import android.webkit.GeolocationPermissions
import android.webkit.PermissionRequest
import android.webkit.RenderProcessGoneDetail
import android.webkit.SslErrorHandler
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebResourceError
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.webkit.JavaScriptReplyProxy
import androidx.webkit.ScriptHandler
import androidx.webkit.WebMessageCompat
import androidx.webkit.WebMessagePortCompat
import androidx.webkit.WebSettingsCompat
import androidx.webkit.WebViewCompat
import androidx.webkit.WebViewFeature
import org.json.JSONArray
import org.json.JSONObject
import org.json.JSONTokener
import java.io.ByteArrayInputStream
import java.io.ByteArrayOutputStream
import java.util.UUID
import java.util.concurrent.atomic.AtomicInteger

/**
 * One browser tab: a WebView that outlives the Flutter widget showing it,
 * so switching tabs or locking the app keeps the page as it was. Dart
 * closes it with `closeTab`; the activity may also unload it when memory
 * runs low, keeping its history to restore it later.
 *
 * Privacy defaults: trackers blocked ([Blocker]), ad boxes and cookie
 * banners hidden, fingerprinting noise ([PageScripts]), third-party cookies
 * off, no file or content access, no mixed content, popups only on a tap,
 * camera, microphone and location only after the user agrees, Global
 * Privacy Control sent. Private tabs use their own WebView profile
 * (cookies, storage, cache), removed when the last private tab closes.
 */
@SuppressLint("SetJavaScriptEnabled")
class ZtTab(
    private val activity: Activity,
    val id: String,
    val isPrivate: Boolean,
    desktop: Boolean,
    private val events: (String, Map<String, Any?>) -> Unit,
    private val host: TabHost,
    identity: Identity.Target? = null,
) {
    /** What a tab needs from the activity. */
    interface TabHost {
        fun showFileChooser(
            callback: ValueCallback<Array<Uri>>,
            params: WebChromeClient.FileChooserParams,
        ): Boolean

        fun showFullscreen(view: View, onHidden: () -> Unit)
        fun hideFullscreen()
        fun download(tab: ZtTab, url: String, userAgent: String, disposition: String?, mime: String?, length: Long)
        fun onCrashed(tab: ZtTab)

        /**
         * Asks the user (through Dart) whether [origin] may use [kinds]
         * ("camera", "microphone", "location"); [answer] gets those allowed
         * by both the user and Android.
         */
        fun askPermission(tab: ZtTab, origin: String, kinds: List<String>, answer: (Set<String>) -> Unit)

        /**
         * A page's audio or video started or paused (B26); [title] null
         * when it is gone (new page, tab closed).
         */
        fun mediaChanged(tab: ZtTab, playing: Boolean, title: String?)
    }

    val webView: PageWebView = PageWebView(activity)

    /** What the tab view shows: the page, with pull to reload (B28). */
    val view: PullToRefreshLayout = PullToRefreshLayout(activity, webView) { reload() }
    private val main = Handler(Looper.getMainLooper())
    private val blocked = AtomicInteger(0)

    /** B-1: dangerous sites the user chose to open anyway in this tab. */
    private val unsafeAllowed: MutableSet<String> =
        java.util.Collections.newSetFromMap(java.util.concurrent.ConcurrentHashMap<String, Boolean>())

    /** B-1: warnings shown in this tab, their secret token to the address. */
    private val warnings = java.util.concurrent.ConcurrentHashMap<String, String>()

    /** B-7: what was blocked on this page, host to how many requests. */
    private val blockedHosts = java.util.concurrent.ConcurrentHashMap<String, Int>()
    private var startScript: ScriptHandler? = null

    /** B42: this tab's own identity (null follows the settings and site rules). */
    private var identityTarget: Identity.Target? = identity

    /** The identity the WebView has now, and its page script. */
    private var applied: Identity.Spec? = null
    private var identityScript: ScriptHandler? = null
    private var identityScriptText: String? = null

    /** The identity changed while this tab was in the background. */
    private var identityStale = false
    private var mediaScript: ScriptHandler? = null

    /** B41: the user's scripts, added after the browser's own. */
    private var userScripts: List<ScriptHandler> = emptyList()

    /** Commands the page's user scripts added (GM_registerMenuCommand). */
    private val scriptMenus = LinkedHashMap<String, Pair<JavaScriptReplyProxy, JSONArray>>()

    /** The frame whose media played last, to pause or play it again. */
    private var mediaFrame: JavaScriptReplyProxy? = null
    var mediaPlaying = false
        private set

    /** Host of the page now showing, read by the network thread. */
    @Volatile private var pageHost: String? = null

    /** http:// URLs this tab upgraded to https, to explain a failure. */
    private val upgraded = HashMap<String, String>()

    /** Hosts the user agreed to load over plain http in this tab. */
    private val insecureAllowed = HashSet<String>()

    /** Links this tab removed tracking from since the last finished page. */
    private val cleaned = HashSet<String>()
    private var stateQueued = false
    private var progress = 0
    private var loading = false
    private var sslError = false
    private var desktopMode = desktop
    private var readerable = false

    /** The page has a one-time code field (Fill code from ZT Authenticator). */
    private var codeField = false

    /** The page has payment card fields (Fill card from ZT Wallet). */
    private var cardField = false

    /** The page tells when a code field shows up; else it's checked once loaded. */
    private val codeListener =
        WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER) &&
            WebViewFeature.isFeatureSupported(WebViewFeature.DOCUMENT_START_SCRIPT)
    private var readerPending = false
    private var inReader = false

    /** The URL a JavaScript on/off switch last reloaded, to never loop. */
    private var jsReloadedFor: String? = null

    init {
        if (isPrivate && privateProfileSupported()) {
            // Must come before anything else touches the WebView.
            WebViewCompat.setProfile(webView, PRIVATE_PROFILE)
        }
        val s = webView.settings
        s.javaScriptEnabled = true
        s.domStorageEnabled = true
        s.allowFileAccess = false
        s.allowContentAccess = false
        s.mediaPlaybackRequiresUserGesture = true
        s.setSupportMultipleWindows(true)
        s.javaScriptCanOpenWindowsAutomatically = false
        s.builtInZoomControls = true
        s.displayZoomControls = false
        s.useWideViewPort = true
        s.loadWithOverviewMode = true
        s.mixedContentMode = WebSettings.MIXED_CONTENT_NEVER_ALLOW
        // Sites still need the user's yes (onGeolocationPermissionsShowPrompt).
        s.setGeolocationEnabled(true)
        if (isPrivate) {
            @Suppress("DEPRECATION")
            s.saveFormData = false
            // Without its own profile, at least nothing is kept in the cache.
            if (!privateProfileSupported()) s.cacheMode = WebSettings.LOAD_NO_CACHE
        }
        // Password managers fill sign-in forms through Android's autofill,
        // in private tabs too (nothing is saved by the browser itself).
        webView.importantForAutofill = View.IMPORTANT_FOR_AUTOFILL_YES
        // Look like Chrome rather than an in-app WebView ("; wv" makes some
        // sign-in pages refuse), or like the browser the user picked (B42).
        applyIdentity(null)
        applyDisplay()
        CookieManager.getInstance().setAcceptThirdPartyCookies(webView, false)
        listenForMedia()
        listenForCodeFields()
        listenForCardFields()
        listenForUserScripts()
        refreshScripts()
        webView.webViewClient = Client()
        webView.webChromeClient = Chrome()
        webView.setDownloadListener { url, userAgent, disposition, mime, length ->
            host.download(this, url, userAgent, disposition, mime, length)
        }
        webView.setFindListener { active, count, done ->
            events("find", mapOf("active" to active, "count" to count, "done" to done))
        }
        webView.setOnLongClickListener { onLongPress() }
    }

    // ---- Commands from Dart ------------------------------------------------

    fun load(url: String) {
        val target = upgrade(untracked(url))
        applyJavaScript(target)
        applyIdentity(target)
        webView.loadUrl(target, privacyHeaders())
    }

    fun loadInsecure(url: String) {
        Uri.parse(url).host?.let { insecureAllowed.add(it.lowercase()) }
        applyJavaScript(url)
        applyIdentity(url)
        webView.loadUrl(url, privacyHeaders())
    }

    // Back, forward and reload don't pass shouldOverrideUrlLoading: the
    // identity for the page they lead to is set before they start.

    fun back() {
        identityForHistory(-1)
        webView.goBack()
    }

    fun forward() {
        identityForHistory(1)
        webView.goForward()
    }

    fun reload() {
        if (identityBySite) applyIdentity(webView.url)
        webView.reload()
    }

    private fun identityForHistory(step: Int) {
        if (!identityBySite) return
        val list = webView.copyBackForwardList()
        val item = list.getItemAtIndex(list.currentIndex + step) ?: return
        applyIdentity(item.url)
    }

    /** Shows [html] as if it were [baseUrl]: reader mode or a saved page. */
    fun loadHtml(html: String, baseUrl: String, reader: Boolean) {
        readerPending = reader
        webView.loadDataWithBaseURL(baseUrl, html, "text/html", "utf-8", baseUrl)
    }

    /** Brings back an unloaded tab's history and page (it showed [url]). */
    fun restore(state: Bundle, url: String?): Boolean {
        applyIdentity(url)
        return webView.restoreState(state) != null
    }

    fun saveState(): Bundle = Bundle().also { webView.saveState(it) }

    fun setDesktop(on: Boolean) {
        if (desktopMode == on) return
        desktopMode = on
        applyIdentity(webView.url)
        webView.reload()
    }

    // ---- Identity (B42) ----------------------------------------------------

    /** True when this tab's identity can differ from one site to the next. */
    private val identityBySite: Boolean
        get() = identityTarget?.let { it.pool != null } ?: Identity.bySite

    /**
     * Sets the identity for a page at [url] (null: no page yet): the user
     * agent, its Client Hints, and the page script for the rest. True when
     * it changed. With the default and nothing chosen this is one
     * comparison.
     */
    private fun applyIdentity(url: String?): Boolean {
        val host = url?.let { Uri.parse(it).host }
        val spec = Identity.resolve(activity, identityTarget, desktopMode, isPrivate, host)
        if (spec == applied) return false
        applied = spec
        val s = webView.settings
        if (WebViewFeature.isFeatureSupported(WebViewFeature.USER_AGENT_METADATA)) {
            try {
                WebSettingsCompat.setUserAgentMetadata(s, Identity.metadata(spec))
            } catch (e: Exception) {
                // An engine that refuses a value keeps its own hints.
            }
        }
        s.userAgentString = spec.userAgent
        val script = Identity.script(spec)
        if (script != identityScriptText) {
            identityScriptText = script
            // Before the user's scripts, so they see the same browser.
            if (startScript != null) refreshScripts()
        }
        return true
    }

    /** The user picked an identity for this tab (null: follow the settings). */
    fun setIdentity(target: Identity.Target?) {
        identityTarget = target
        if (applyIdentity(webView.url)) reloadForIdentity(true)
    }

    /** The settings' identity or a site rule changed. */
    fun identityChanged(showing: Boolean) {
        if (applyIdentity(webView.url)) reloadForIdentity(showing)
    }

    /**
     * The page loaded as the old browser: the tab on screen loads it
     * again now, one in the background when it is next shown.
     */
    private fun reloadForIdentity(showing: Boolean) {
        if (webView.url == null || inReader) return
        if (showing) webView.reload() else identityStale = true
    }

    /** This tab came to the front. */
    fun shown() {
        if (!identityStale) return
        identityStale = false
        webView.reload()
    }

    /** Text size and dark pages, after a settings change. */
    fun applyDisplay() {
        val s = webView.settings
        s.textZoom = textZoom
        if (WebViewFeature.isFeatureSupported(WebViewFeature.ALGORITHMIC_DARKENING)) {
            // Darkens pages without a dark design when the phone is in dark
            // mode; pages with their own dark design use it either way.
            WebSettingsCompat.setAlgorithmicDarkeningAllowed(s, darkPages)
        }
    }

    /** Re-adds the document-start scripts after a settings or list change. */
    fun refreshScripts() {
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.DOCUMENT_START_SCRIPT)) return
        startScript?.remove()
        startScript = WebViewCompat.addDocumentStartJavaScript(webView, PageScripts.documentStart(), setOf("*"))
        identityScript?.remove()
        identityScript = identityScriptText?.let {
            WebViewCompat.addDocumentStartJavaScript(webView, it, setOf("*"))
        }
        mediaScript?.remove()
        mediaScript = if (WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)) {
            WebViewCompat.addDocumentStartJavaScript(webView, PageScripts.media(backgroundPlay), setOf("*"))
        } else {
            null
        }
        refreshUserScripts()
    }

    // ---- User scripts (B41) ------------------------------------------------

    /** Adds the user's scripts again (they or what they store changed). */
    fun refreshUserScripts() {
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.DOCUMENT_START_SCRIPT)) return
        for (h in userScripts) h.remove()
        userScripts = UserScripts.injections(activity, isPrivate).map {
            WebViewCompat.addDocumentStartJavaScript(webView, it, setOf("*"))
        }
    }

    /**
     * Messages from user scripts (see assets/userscripts/runtime.js). The
     * site is the frame's real origin, never what the message says.
     */
    private fun listenForUserScripts() {
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)) return
        WebViewCompat.addWebMessageListener(webView, "ztUserScripts", setOf("*")) { _, message, origin, isMainFrame, reply ->
            val msg = try {
                JSONObject(message.data ?: return@addWebMessageListener)
            } catch (e: Exception) {
                return@addWebMessageListener
            }
            val script = UserScripts.script(msg.optString("s")) ?: return@addWebMessageListener
            if (isPrivate && !script.allowPrivate) return@addWebMessageListener
            val originHost = origin.host?.lowercase()
            when (msg.optString("t")) {
                "set" -> if (!isPrivate) UserScripts.setValue(activity, script.id, msg.optString("k"), msg.optString("v"))
                "del" -> if (!isPrivate) UserScripts.setValue(activity, script.id, msg.optString("k"), null)
                "xhr" -> UserScripts.request(msg, script, originHost, isPrivate, webView.settings.userAgentString) {
                    try { reply.postMessage(it) } catch (e: Exception) { }
                }
                "abort" -> UserScripts.abort(script.id, msg.optString("n"))
                "tab" -> {
                    val url = msg.optString("url")
                    if (script.grants.any { it.equals("GM_openInTab", true) || it.equals("GM.openInTab", true) } &&
                        (url.startsWith("https://") || url.startsWith("http://"))
                    ) {
                        events("openTab", mapOf("url" to url, "private" to isPrivate))
                    }
                }
                "clip" -> if (script.grants.any { it.equals("GM_setClipboard", true) || it.equals("GM.setClipboard", true) }) {
                    val cm = activity.getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
                    cm.setPrimaryClip(ClipData.newPlainText(script.name, msg.optString("text")))
                }
                "notify" -> if (script.grants.any { it.equals("GM_notification", true) || it.equals("GM.notification", true) }) {
                    events(
                        "scriptNotice",
                        mapOf("script" to script.name, "title" to msg.optString("title"), "text" to msg.optString("text")),
                    )
                }
                "menu" -> if (isMainFrame) {
                    val cmds = msg.optJSONArray("cmds") ?: JSONArray()
                    if (cmds.length() == 0) scriptMenus.remove(script.id) else scriptMenus[script.id] = reply to cmds
                }
            }
        }
    }

    /** The page's user script commands: script, name, s (script id), i. */
    fun scriptCommands(): List<Map<String, Any?>> {
        val out = ArrayList<Map<String, Any?>>()
        for ((id, entry) in scriptMenus) {
            val name = UserScripts.script(id)?.name ?: continue
            for (k in 0 until entry.second.length()) {
                val c = entry.second.optJSONObject(k) ?: continue
                out.add(mapOf("script" to name, "name" to c.optString("n"), "s" to id, "i" to c.optInt("i")))
            }
        }
        return out
    }

    fun runScriptCommand(scriptId: String, commandId: Int) {
        val proxy = scriptMenus[scriptId]?.first ?: return
        try {
            proxy.postMessage(JSONObject().put("t", "menu").put("s", scriptId).put("i", commandId).toString())
        } catch (e: Exception) {
            // The page is gone.
        }
    }

    /** Media events from every frame of the page (see [PageScripts.media]). */
    private fun listenForMedia() {
        if (!WebViewFeature.isFeatureSupported(WebViewFeature.WEB_MESSAGE_LISTENER)) return
        WebViewCompat.addWebMessageListener(webView, "ztMedia", setOf("*")) { _, message, _, _, reply ->
            val data = message.data ?: return@addWebMessageListener
            val json = try {
                org.json.JSONObject(data)
            } catch (e: Exception) {
                return@addWebMessageListener
            }
            when (json.optString("s")) {
                "play" -> {
                    mediaFrame = reply
                    mediaPlaying = true
                    host.mediaChanged(this, true, json.optString("t").ifBlank { webView.title ?: "" })
                }
                "pause" -> if (reply == mediaFrame && mediaPlaying) {
                    mediaPlaying = false
                    host.mediaChanged(this, false, webView.title ?: "")
                }
            }
        }
    }

    // ---- Fill code (one-time codes from ZT Authenticator) ------------------

    /** The host of the page now showing, the domain a code is asked for. */
    val currentHost: String? get() = pageHost?.lowercase()

    /** The top frame says when it has a code field ([PageScripts.CODE_FIELDS]). */
    private fun listenForCodeFields() {
        if (!codeListener) return
        WebViewCompat.addWebMessageListener(webView, "ztCode", setOf("*")) { _, message, origin, isMainFrame, _ ->
            // A message from the page that was showing before is ignored.
            if (!isMainFrame || origin.host?.lowercase() != currentHost) return@addWebMessageListener
            val now = message.data == "1"
            if (now != codeField) {
                codeField = now
                queueState()
            }
        }
        WebViewCompat.addDocumentStartJavaScript(webView, PageScripts.CODE_FIELDS, setOf("*"))
    }

    /** Without the listener: looks for a code field once the page loaded. */
    private fun checkCodeField(view: WebView, url: String) {
        if (inReader || !view.settings.javaScriptEnabled || !url.startsWith("http")) return
        view.evaluateJavascript(PageScripts.HAS_CODE_FIELD) { result ->
            val now = result == "true"
            if (now != codeField && view.url == url) {
                codeField = now
                queueState()
            }
        }
    }

    /**
     * Types [code] into the page's code field. Only into the top frame of
     * the page on [forHost], the domain the code was given for; false when
     * the tab moved on or there is no field.
     */
    fun fillCode(code: String, forHost: String, done: (Boolean) -> Unit) {
        if (inReader || !webView.settings.javaScriptEnabled || currentHost != forHost) {
            done(false)
            return
        }
        webView.evaluateJavascript(PageScripts.fillCode(code)) { done(it == "true") }
    }

    // ---- Fill card (payment card details from ZT Wallet) -------------------

    /** The top frame of an https page says when it has card fields ([PageScripts.CARD_FIELDS]). */
    private fun listenForCardFields() {
        if (!codeListener) return
        WebViewCompat.addWebMessageListener(webView, "ztCard", setOf("*")) { _, message, origin, isMainFrame, _ ->
            // The script only runs on https pages; a message from the page
            // that was showing before is ignored.
            if (!isMainFrame || origin.scheme != "https" || origin.host?.lowercase() != currentHost) {
                return@addWebMessageListener
            }
            val now = message.data == "1"
            if (now != cardField) {
                cardField = now
                queueState()
            }
        }
        WebViewCompat.addDocumentStartJavaScript(webView, PageScripts.CARD_FIELDS, setOf("*"))
    }

    /** Without the listener: looks for card fields once the page loaded. */
    private fun checkCardField(view: WebView, url: String) {
        if (inReader || !view.settings.javaScriptEnabled || !url.startsWith("https://")) return
        view.evaluateJavascript(PageScripts.HAS_CARD_FIELD) { result ->
            val now = result == "true"
            if (now != cardField && view.url == url) {
                cardField = now
                queueState()
            }
        }
    }

    /** Whether the page now showing came over https without a certificate error. */
    val secureNow: Boolean get() = webView.url?.startsWith("https://") == true && !sslError

    /**
     * Types [card] into the page's card fields. Only into the top frame of
     * an https page on [forHost], the site the card was picked for; false
     * when the tab moved on, the page isn't safe, or there is no field.
     */
    fun fillCard(card: Map<String, String>, forHost: String, done: (Boolean) -> Unit) {
        if (inReader || !webView.settings.javaScriptEnabled || currentHost != forHost || !secureNow) {
            done(false)
            return
        }
        webView.evaluateJavascript(PageScripts.fillCard(card)) { done(it == "true") }
    }

    /** Pauses or plays again the media that played last ("pause", "play"). */
    fun mediaControl(command: String) {
        try {
            mediaFrame?.postMessage(command)
        } catch (e: Exception) {
            // The frame is gone.
        }
    }

    /** The selected text on the page (JSON string). */
    fun selection(done: (String?) -> Unit) {
        if (!webView.settings.javaScriptEnabled) {
            done(null)
            return
        }
        webView.evaluateJavascript(PageScripts.SELECTION) { done(it) }
    }

    /** The page as a Readability article (JSON string, or "null"). */
    // ---- Translation (B16) --------------------------------------------------

    /** Names this tab's translation state on its pages. */
    private val translateKey = "__zt" + java.util.UUID.randomUUID().toString().replace("-", "").take(12)
    private var translateGen = 0
    private var translator: Translator? = null
    private var translatedFrom: String? = null
    private var translatedTo: String? = null
    private var translating = false
    private var translateDone = 0
    private var translateTotal = 0

    /** Keep translating pages of this site in this tab, as Firefox does. */
    private var keepTranslating: Triple<String, String, String>? = null

    /** The page's declared language and some of its text, as JSON. */
    fun pageLanguage(done: (String?) -> Unit) {
        if (!webView.settings.javaScriptEnabled) {
            done(null)
            return
        }
        webView.evaluateJavascript(PageScripts.PAGE_LANGUAGE) { raw -> done(decodeJsString(raw)) }
    }

    /**
     * Translates the page on the phone with [with]: the text of each block
     * goes to the translator, visible blocks first, and comes back into
     * the same text nodes (links, buttons and layout stay as they are).
     * Content added later is translated as it appears. False when the
     * page's JavaScript is off (needed to read and write its text).
     */
    fun translatePage(with: Translator, from: String, to: String): Boolean {
        if (!webView.settings.javaScriptEnabled) return false
        if (translatedTo != null) restoreText()
        val gen = ++translateGen
        translator = with
        translatedFrom = from
        translatedTo = to
        translating = true
        translateDone = 0
        translateTotal = 0
        keepTranslating = pageHost?.let { Triple(Blocker.siteOf(it), from, to) }
        sendState()
        collectMore(gen)
        return true
    }

    /** Back to the page's own text; stops translating this site. */
    fun showOriginal() {
        keepTranslating = null
        restoreText()
        sendState()
    }

    private fun restoreText() {
        translateGen++
        if (translatedTo != null) {
            webView.evaluateJavascript(PageScripts.translate(activity, translateKey) + ".restore()", null)
        }
        translatedFrom = null
        translatedTo = null
        translating = false
    }

    private fun collectMore(gen: Int) {
        val script = PageScripts.translate(activity, translateKey)
        webView.evaluateJavascript("$script.collect(400)") { raw ->
            if (gen != translateGen) return@evaluateJavascript
            val groups = try {
                JSONArray(decodeJsString(raw) ?: "[]")
            } catch (e: Exception) {
                JSONArray()
            }
            if (groups.length() == 0) {
                translating = false
                sendState()
                watchForMore(gen)
                return@evaluateJavascript
            }
            translating = true
            translateTotal += groups.length()
            queueState()
            translateChunk(gen, groups, 0)
        }
    }

    private fun translateChunk(gen: Int, groups: JSONArray, start: Int) {
        val engine = translator ?: return
        val from = translatedFrom ?: return
        val to = translatedTo ?: return
        val end = minOf(start + 12, groups.length())
        val texts = (start until end).map { groups.getJSONArray(it).getString(1) }
        engine.translate(from, to, texts, true) { out, error ->
            if (gen != translateGen) return@translate
            if (out == null || out.size != texts.size) {
                restoreText()
                keepTranslating = null
                events("translateFailed", mapOf("error" to (error ?: "failed")))
                sendState()
                return@translate
            }
            val results = JSONArray()
            for (i in out.indices) {
                results.put(JSONArray().put(groups.getJSONArray(start + i).getInt(0)).put(out[i]))
            }
            webView.evaluateJavascript(
                PageScripts.translate(activity, translateKey) + ".apply($results)",
                null,
            )
            translateDone += end - start
            queueState()
            if (end < groups.length()) translateChunk(gen, groups, end) else collectMore(gen)
        }
    }

    /** New content on a translated page (more results, comments): translate it too. */
    private fun watchForMore(gen: Int) {
        main.postDelayed({
            if (gen != translateGen) return@postDelayed
            webView.evaluateJavascript(PageScripts.translate(activity, translateKey) + ".dirty") { dirty ->
                if (gen != translateGen) return@evaluateJavascript
                if (dirty == "true") collectMore(gen) else watchForMore(gen)
            }
        }, 2500)
    }

    /** A string a script returned (evaluateJavascript gives it JSON-quoted). */
    private fun decodeJsString(raw: String?): String? =
        try {
            JSONTokener(raw ?: "null").nextValue() as? String
        } catch (e: Exception) {
            null
        }

    fun extractArticle(done: (String?) -> Unit) {
        if (!webView.settings.javaScriptEnabled) {
            done(null)
            return
        }
        webView.evaluateJavascript(PageScripts.extractArticle(activity)) { done(it) }
    }

    /**
     * Holds on to a blob: file the page offered as a download (pages often
     * revoke the address right after the click), and reads it back a piece
     * at a time once the download starts (B34): no size limit, and never
     * the whole file in memory. Null when the engine can't (old WebView,
     * JavaScript off).
     */
    fun holdBlob(url: String): BlobStream? {
        val supported = listOf(
            WebViewFeature.CREATE_WEB_MESSAGE_CHANNEL,
            WebViewFeature.POST_WEB_MESSAGE,
            WebViewFeature.WEB_MESSAGE_PORT_SET_MESSAGE_CALLBACK,
            WebViewFeature.WEB_MESSAGE_CALLBACK_ON_MESSAGE,
            WebViewFeature.WEB_MESSAGE_PORT_POST_MESSAGE,
        ).all { WebViewFeature.isFeatureSupported(it) }
        if (!supported || !webView.settings.javaScriptEnabled) return null
        val ports = WebViewCompat.createWebMessageChannel(webView)
        val stream = BlobStream(ports[0], main)
        ports[0].setWebMessageCallback(object : WebMessagePortCompat.WebMessageCallbackCompat() {
            override fun onMessage(port: WebMessagePortCompat, message: WebMessageCompat?) {
                stream.receive(message?.data)
            }
        })
        val key = UUID.randomUUID().toString()
        webView.evaluateJavascript(PageScripts.holdBlob(url, key, BlobStream.PIECE)) {
            WebViewCompat.postWebMessage(webView, WebMessageCompat(key, arrayOf(ports[1])), Uri.parse("*"))
        }
        return stream
    }

    /** The pieces of a held blob, pulled by the download engine. */
    class BlobStream(private val port: WebMessagePortCompat, private val main: Handler) : DownloadEngine.ChunkSource {
        private val queue = java.util.concurrent.LinkedBlockingQueue<String>()
        @Volatile private var closed = false

        /** The blob's size once the page has read it; -1 until then. */
        @Volatile var size: Long = -1
            private set

        fun receive(data: String?) {
            if (data == null) return
            if (data.startsWith("size:")) {
                size = data.substring(5).toLongOrNull() ?: -1
                return
            }
            queue.offer(data)
        }

        private fun post(text: String) = main.post {
            try { port.postMessage(WebMessageCompat(text)) } catch (e: Exception) { }
        }

        override fun next(): ByteArray? {
            if (closed) throw java.io.IOException("closed")
            post("next")
            val msg = queue.poll(60, java.util.concurrent.TimeUnit.SECONDS) ?: throw java.io.IOException("timeout")
            return when {
                msg == "end" -> {
                    cancel()
                    null
                }
                msg.startsWith("c:") -> android.util.Base64.decode(msg.substring(2), android.util.Base64.DEFAULT)
                else -> throw java.io.IOException("page")
            }
        }

        override fun cancel() {
            if (closed) return
            closed = true
            queue.offer("error")
            main.post {
                try { port.postMessage(WebMessageCompat("stop")) } catch (e: Exception) { }
                try { port.close() } catch (e: Exception) { }
            }
        }

        companion object {
            /** Bytes per piece read from the page. */
            const val PIECE = 512 * 1024
        }
    }

    /**
     * While a video is full screen, Chromium draws the page through the
     * full-screen view and this WebView only paints its background. When
     * the video leaves full screen the page comes back to this WebView,
     * but inside Flutter's platform view it could stay blank (dark) until
     * a reload. Taking the WebView out of its place and putting it back
     * makes Chromium set its drawing up again, the way showing a tab does;
     * the later redraws cover the moment the system bars come back and the
     * page changes size.
     */
    private fun restorePageAfterFullscreen() {
        main.post {
            if (pageGone) return@post
            view.reseatPage()
            redrawPage()
        }
        for (delay in longArrayOf(150, 500)) {
            main.postDelayed({ if (!pageGone) redrawPage() }, delay)
        }
    }

    private fun redrawPage() {
        webView.invalidate()
        view.invalidate()
        (view.parent as? View)?.invalidate()
    }

    /** Set by [destroy]: nothing may touch the WebView after it. */
    private var pageGone = false

    fun destroy() {
        pageGone = true
        if (mediaFrame != null) host.mediaChanged(this, false, null)
        mediaPlaying = false
        mediaFrame = null
        (view.parent as? ViewGroup)?.removeView(view)
        webView.stopLoading()
        webView.destroy()
    }

    /** B-1: "Back to safety" or "Open the site anyway" on the warning page. */
    private fun onSafetyAction(action: Uri) {
        // Only a warning this tab showed can be answered: a page that loads
        // these links itself has no token and is ignored.
        val url = action.getQueryParameter("t")?.let { warnings.remove(it) } ?: return
        when (action.path) {
            "/proceed" -> {
                val host = Uri.parse(url).host?.lowercase() ?: return
                unsafeAllowed.add(host)
                webView.loadUrl(url, privacyHeaders())
            }
            else -> {
                // Back past the warning; with nothing before it, Dart
                // opens the start page.
                if (webView.canGoBack()) webView.goBack() else events("unsafeLeave", emptyMap())
            }
        }
    }

    /** B-7: the hosts blocked on the page now showing, with counts. */
    fun blockedHosts(): Map<String, Int> = HashMap(blockedHosts)

    fun queueState() {
        if (stateQueued) return
        stateQueued = true
        main.postDelayed({
            stateQueued = false
            sendState()
        }, 120)
    }

    fun sendState() {
        val url = webView.url
        events(
            "state",
            mapOf(
                "url" to url,
                "title" to webView.title,
                "progress" to progress,
                "loading" to loading,
                "canGoBack" to webView.canGoBack(),
                "canGoForward" to webView.canGoForward(),
                "secure" to (url != null && url.startsWith("https://") && !sslError),
                "blocked" to blocked.get(),
                "desktop" to desktopMode,
                "identity" to (applied?.id ?: Identity.DEFAULT),
                "readerable" to readerable,
                "codeField" to (codeField && !inReader),
                "cardField" to (cardField && !inReader && url != null && url.startsWith("https://") && !sslError),
                "reader" to inReader,
                "javascript" to webView.settings.javaScriptEnabled,
                "translatedFrom" to translatedFrom,
                "translatedTo" to translatedTo,
                "translating" to translating,
                "translateDone" to translateDone,
                "translateTotal" to translateTotal,
            ),
        )
    }

    // ---- Internals ---------------------------------------------------------

    /** JavaScript off on sites the user chose; applies from the next load. */
    private fun applyJavaScript(url: String): Boolean {
        val h = Uri.parse(url).host?.lowercase() ?: return false
        val want = Blocker.siteOf(h) !in jsOffSites
        if (webView.settings.javaScriptEnabled == want) return false
        webView.settings.javaScriptEnabled = want
        return true
    }

    private fun privacyHeaders(): Map<String, String> = mapOf("Sec-GPC" to "1", "DNT" to "1")

    /** http:// becomes https:// when HTTPS-only is on, unless allowed. */
    /**
     * [url] without tracking tags and redirect wrappers, unless the user
     * turned protection off for the site it leads to. A link this tab
     * already cleaned once during this page load is left alone, so a site
     * that keeps adding its tag back can't cause a loop.
     */
    private fun untracked(url: String): String {
        if (!LinkCleaner.enabled) return url
        val clean = LinkCleaner.clean(url)
        if (clean == url) return url
        if (Blocker.siteOf(LinkCleaner.hostOf(clean)) in Blocker.allowedSites) return url
        if (!cleaned.add(url)) return url
        if (cleaned.size > 50) cleaned.clear()
        return clean
    }

    private fun upgrade(url: String): String {
        if (!httpsOnly || !url.startsWith("http://")) return url
        val h = Uri.parse(url).host?.lowercase() ?: return url
        if (h in insecureAllowed || isLocal(h)) return url
        val https = "https://" + url.removePrefix("http://")
        upgraded[https] = url
        return https
    }

    private fun onLongPress(): Boolean {
        val hit = webView.hitTestResult
        val extra = hit.extra ?: return false
        return when (hit.type) {
            WebView.HitTestResult.SRC_ANCHOR_TYPE -> {
                events("contextMenu", mapOf("link" to extra, "image" to null))
                true
            }
            WebView.HitTestResult.IMAGE_TYPE -> {
                events("contextMenu", mapOf("link" to null, "image" to extra))
                true
            }
            WebView.HitTestResult.SRC_IMAGE_ANCHOR_TYPE -> {
                // The link around the image comes back asynchronously.
                val msg = Handler(Looper.getMainLooper()) { m ->
                    events(
                        "contextMenu",
                        mapOf("link" to m.data.getString("url"), "image" to extra),
                    )
                    true
                }.obtainMessage()
                webView.requestFocusNodeHref(msg)
                true
            }
            else -> false
        }
    }

    private fun checkReaderable(view: WebView, url: String) {
        if (inReader || !view.settings.javaScriptEnabled ||
            !(url.startsWith("https://") || url.startsWith("http://"))
        ) {
            return
        }
        view.evaluateJavascript(PageScripts.readerable(activity)) { result ->
            val now = result == "true"
            if (now != readerable && view.url == url) {
                readerable = now
                queueState()
            }
        }
    }

    private inner class Client : WebViewClient() {
        override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
            if (!request.isForMainFrame) return false
            val url = request.url.toString()
            // B-1: the warning page's two links.
            if (request.url.host == SafeBrowsing.ACTION_HOST) {
                onSafetyAction(request.url)
                return true
            }
            // A redirect to a dangerous site: load it again so that
            // shouldInterceptRequest shows the warning instead.
            val target = request.url.host?.lowercase()
            if (request.isRedirect && target != null && !unsafeAllowed.contains(target) &&
                SafeBrowsing.check(target) != null
            ) {
                view.loadUrl(url, privacyHeaders())
                return true
            }
            // B41: a link to a user script offers to install it (as
            // Tampermonkey does), instead of showing its code.
            val scheme = request.url.scheme?.lowercase()
            if ((scheme == "https" || scheme == "http") &&
                (request.url.path ?: "").lowercase().endsWith(".user.js") &&
                request.method.equals("GET", true)
            ) {
                events("userScript", mapOf("url" to url))
                return true
            }
            return when (request.url.scheme?.lowercase()) {
                "https" -> {
                    // A wrapper on https can hold an http address: that one
                    // goes through HTTPS-only like any other.
                    val target = upgrade(untracked(url))
                    applyJavaScript(target)
                    // B42: a site with another identity starts again as
                    // that browser (this request already said the old one).
                    val switched = identityBySite && applyIdentity(target)
                    if (target == url && !switched) {
                        false
                    } else {
                        view.loadUrl(target, privacyHeaders())
                        true
                    }
                }
                "about", "data", "blob", "javascript" -> false
                "http" -> {
                    val target = upgrade(untracked(url))
                    applyJavaScript(target)
                    val switched = identityBySite && applyIdentity(target)
                    if (target == url && !switched) {
                        false
                    } else {
                        view.loadUrl(target, privacyHeaders())
                        true
                    }
                }
                // mailto:, tel:, intent://, market:// ... Dart asks first.
                else -> {
                    events("external", mapOf("url" to url))
                    true
                }
            }
        }

        override fun onPageStarted(view: WebView, url: String, favicon: Bitmap?) {
            pageHost = Uri.parse(url).host
            identityStale = false
            scriptMenus.clear()
            // A new page: its translation (if any) starts again once loaded.
            translateGen++
            translatedFrom = null
            translatedTo = null
            translating = false
            // A new page: what played on the old one has stopped.
            if (mediaFrame != null) {
                mediaPlaying = false
                mediaFrame = null
                host.mediaChanged(this@ZtTab, false, null)
            }
            blocked.set(0)
            blockedHosts.clear()
            sslError = false
            loading = true
            readerable = false
            codeField = false
            cardField = false
            inReader = readerPending
            readerPending = false
            // Back, forward and reload skip shouldOverrideUrlLoading: catch
            // a JavaScript switch that doesn't match this site, once.
            if (!inReader && url.startsWith("http") && applyJavaScript(url) && jsReloadedFor != url) {
                jsReloadedFor = url
                view.stopLoading()
                view.reload()
            }
            queueState()
        }

        override fun onPageCommitVisible(view: WebView, url: String) {
            if (inReader) return
            Blocker.siteCss(Uri.parse(url).host)?.let { css ->
                if (view.settings.javaScriptEnabled) view.evaluateJavascript(PageScripts.siteCss(css), null)
            }
        }

        override fun onPageFinished(view: WebView, url: String) {
            loading = false
            cleaned.clear()
            sendState()
            checkReaderable(view, url)
            if (!codeListener) {
                checkCodeField(view, url)
                checkCardField(view, url)
            }
            // Translating this site in this tab: the next page is too.
            val keep = keepTranslating
            val engine = translator
            val host = Uri.parse(url).host
            if (keep != null && engine != null && host != null && translatedTo == null) {
                if (Blocker.siteOf(host) == keep.first) {
                    translatePage(engine, keep.second, keep.third)
                } else {
                    keepTranslating = null
                }
            }
            if (!isPrivate && !inReader && (url.startsWith("http://") || url.startsWith("https://"))) {
                events("visited", mapOf("url" to url, "title" to view.title))
            }
        }

        override fun doUpdateVisitedHistory(view: WebView, url: String, isReload: Boolean) {
            pageHost = Uri.parse(url).host
            queueState()
        }

        override fun shouldInterceptRequest(view: WebView, request: WebResourceRequest): WebResourceResponse? {
            if (request.isForMainFrame) {
                // B-1: a phishing or malware site shows a warning instead.
                val h = request.url.host?.lowercase() ?: return null
                if (h == SafeBrowsing.ACTION_HOST || unsafeAllowed.contains(h)) return null
                val kind = SafeBrowsing.check(h) ?: return null
                val token = java.util.UUID.randomUUID().toString().replace("-", "")
                if (warnings.size > 32) warnings.clear()
                warnings[token] = request.url.toString()
                return SafeBrowsing.warningPage(request.url.toString(), h, kind, token)
            }
            if (Blocker.shouldBlock(request.url.host, pageHost)) {
                blocked.incrementAndGet()
                request.url.host?.lowercase()?.let { h ->
                    if (blockedHosts.size < MAX_BLOCKED_HOSTS || blockedHosts.containsKey(h)) {
                        blockedHosts.merge(h, 1, Int::plus)
                    }
                }
                main.post { queueState() }
                return WebResourceResponse("text/plain", "utf-8", 403, "Blocked", emptyMap(), ByteArrayInputStream(ByteArray(0)))
            }
            return null
        }

        override fun onReceivedError(view: WebView, request: WebResourceRequest, error: WebResourceError) {
            if (!request.isForMainFrame) return
            val url = request.url.toString()
            val insecure = upgraded.remove(url)
            if (insecure != null) {
                events("httpsFailed", mapOf("url" to insecure))
            }
        }

        override fun onReceivedSslError(view: WebView, handler: SslErrorHandler, error: SslError) {
            // Never proceed past a bad certificate.
            sslError = true
            handler.cancel()
            events("sslError", mapOf("url" to error.url))
            queueState()
        }

        override fun onRenderProcessGone(view: WebView, detail: RenderProcessGoneDetail): Boolean {
            host.onCrashed(this@ZtTab)
            return true
        }
    }

    private inner class Chrome : WebChromeClient() {
        override fun onProgressChanged(view: WebView, newProgress: Int) {
            progress = newProgress
            queueState()
        }

        override fun onReceivedTitle(view: WebView, title: String?) = queueState()

        override fun onReceivedIcon(view: WebView, icon: Bitmap) {
            val size = 64
            val scaled = Bitmap.createScaledBitmap(icon, size, size, true)
            val out = ByteArrayOutputStream()
            scaled.compress(Bitmap.CompressFormat.PNG, 100, out)
            events("favicon", mapOf("png" to out.toByteArray()))
        }

        override fun onCreateWindow(view: WebView, isDialog: Boolean, isUserGesture: Boolean, resultMsg: Message): Boolean {
            // Pop-ups only on a tap; they open as a new tab.
            if (!isUserGesture) return false
            val catcher = WebView(activity)
            if (isPrivate && privateProfileSupported()) {
                WebViewCompat.setProfile(catcher, PRIVATE_PROFILE)
            }
            catcher.webViewClient = object : WebViewClient() {
                private var sent = false

                private fun open(url: String) {
                    if (sent) return
                    sent = true
                    events("openTab", mapOf("url" to url, "private" to isPrivate))
                    main.post { catcher.destroy() }
                }

                override fun shouldOverrideUrlLoading(v: WebView, request: WebResourceRequest): Boolean {
                    open(request.url.toString())
                    return true
                }

                override fun onPageStarted(v: WebView, url: String, favicon: Bitmap?) {
                    if (url != "about:blank") {
                        v.stopLoading()
                        open(url)
                    }
                }
            }
            (resultMsg.obj as WebView.WebViewTransport).webView = catcher
            resultMsg.sendToTarget()
            return true
        }

        override fun onShowFileChooser(
            webView: WebView,
            filePathCallback: ValueCallback<Array<Uri>>,
            fileChooserParams: FileChooserParams,
        ): Boolean = host.showFileChooser(filePathCallback, fileChooserParams)

        override fun onShowCustomView(view: View, callback: CustomViewCallback) {
            host.showFullscreen(view) { callback.onCustomViewHidden() }
        }

        override fun onHideCustomView() {
            host.hideFullscreen()
            restorePageAfterFullscreen()
        }

        /** Camera and microphone: asked per site; anything else refused. */
        override fun onPermissionRequest(request: PermissionRequest) {
            val kinds = ArrayList<String>()
            for (r in request.resources) {
                when (r) {
                    PermissionRequest.RESOURCE_VIDEO_CAPTURE -> kinds.add("camera")
                    PermissionRequest.RESOURCE_AUDIO_CAPTURE -> kinds.add("microphone")
                    else -> {
                        request.deny()
                        return
                    }
                }
            }
            if (kinds.isEmpty()) {
                request.deny()
                return
            }
            host.askPermission(this@ZtTab, request.origin.toString(), kinds) { allowed ->
                val grant = ArrayList<String>()
                if ("camera" in allowed) grant.add(PermissionRequest.RESOURCE_VIDEO_CAPTURE)
                if ("microphone" in allowed) grant.add(PermissionRequest.RESOURCE_AUDIO_CAPTURE)
                try {
                    if (grant.size == kinds.size) request.grant(grant.toTypedArray()) else request.deny()
                } catch (e: IllegalStateException) {
                    // The page gave up waiting.
                }
            }
        }

        override fun onGeolocationPermissionsShowPrompt(origin: String, callback: GeolocationPermissions.Callback) {
            host.askPermission(this@ZtTab, origin, listOf("location")) { allowed ->
                // Not retained by the engine: Dart remembers the answer.
                callback.invoke(origin, "location" in allowed, false)
            }
        }
    }

    companion object {
        const val PRIVATE_PROFILE = "zt-private"

        /** HTTPS-only mode, pushed from Dart (`setPrivacy`). */
        @Volatile var httpsOnly = true

        /** Sites (registrable domains) where JavaScript is off. */
        @Volatile var jsOffSites: Set<String> = emptySet()

        /** Keep media playing in the background (B26), pushed from Dart. */
        @Volatile var backgroundPlay = true

        /** Page text size in percent, and dark pages; pushed from Dart. */
        @Volatile var textZoom = 100
        @Volatile var darkPages = true

        /** Hosts remembered per page for the shield panel (B-7). */
        const val MAX_BLOCKED_HOSTS = 300

        /** B28: pull down at the top of a page to reload it. */
        @Volatile var pullToRefresh = true

        fun privateProfileSupported(): Boolean =
            WebViewFeature.isFeatureSupported(WebViewFeature.MULTI_PROFILE)

        private fun isLocal(host: String) =
            host == "localhost" || host.endsWith(".local") || host.startsWith("192.168.") ||
                host.startsWith("10.") || host == "127.0.0.1"
    }
}
