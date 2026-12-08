import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_trust_core/zero_trust_core.dart';
import 'package:zerotrust_browser/browser/cookie_auto_clear.dart';
import 'package:zerotrust_browser/data/browser_data.dart';
import 'package:zerotrust_browser/data/models.dart';
import 'package:zerotrust_browser/engine/engine.dart';
import 'package:zerotrust_browser/l10n/l10n.dart';
import 'package:zerotrust_browser/pages/settings_page.dart';

/// The settings as these tests keep them: in memory, no account.
class _Settings extends Notifier<BrowserSettings> {
  static BrowserSettings initial = const BrowserSettings();

  @override
  BrowserSettings build() => initial;

  void set(BrowserSettings s) => state = s;
}

final _settingsProvider = NotifierProvider<_Settings, BrowserSettings>(
  _Settings.new,
);

class _Data extends BrowserData {
  _Data(super.ref);

  @override
  Future<void> saveSettings(BrowserSettings s) async =>
      ref.read(_settingsProvider.notifier).set(s);
}

class _NoAutoClear extends CookieAutoClear {
  _NoAutoClear(super.ref);

  @override
  Future<void> forget() async {}
}

/// Every group of the browser's settings on one scrolling page, the way
/// the shared settings screen draws a group: its name, then its rows.
class _AllGroups extends ConsumerWidget {
  const _AllGroups(this.onGroups);

  final void Function(List<ZtSettingsGroup>) onGroups;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final List<ZtSettingsGroup> groups = const BrowserSettingsPage().groups(
      context,
      ref,
    );
    onGroups(groups);
    // Not a lazy list: every row is built, on screen or not.
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: <Widget>[
            for (final ZtSettingsGroup g in groups) ...<Widget>[
              ListTile(
                key: ValueKey<String>('group-${g.id}'),
                leading: Icon(g.icon),
                title: Text(g.title),
                subtitle: Text(g.summary ?? ''),
              ),
              for (final ZtSettingsRow r in g.rows)
                r.isHeader ? ListTile(title: Text(r.title!)) : r.child!,
            ],
          ],
        ),
      ),
    );
  }
}

/// The browser's settings sorted into groups for the shared settings
/// screen: nothing lost in the move, every row found by search, in English
/// and Hebrew, drawn with the app's look.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const MethodChannel channel = MethodChannel('test/settings_engine');
  late ProviderContainer container;
  late List<ZtSettingsGroup> groups;

  setUp(() {
    _Settings.initial = const BrowserSettings();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async => null);
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Future<void> pump(
    WidgetTester tester, {
    String locale = 'en',
    Size screen = const Size(412, 915),
    double textScale = 1,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = screen;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    container = ProviderContainer(
      // The fake engine answers nothing: no retries of what it cannot say.
      retry: (int count, Object error) => null,
      overrides: [
        browserEngineProvider.overrideWithValue(BrowserEngine(channel)),
        browserSettingsProvider.overrideWith(
          (ref) => ref.watch(_settingsProvider),
        ),
        browserDataProvider.overrideWith(_Data.new),
        cookieAutoClearProvider.overrideWith(_NoAutoClear.new),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ZtTheme.dark(accent: const Color(0xFFF97316)),
          locale: Locale(locale),
          localizationsDelegates: AppL10n.localizationsDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: _AllGroups((List<ZtSettingsGroup> g) => groups = g),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<String> titles(String id) => <String>[
    for (final ZtSettingsRow r in groups.firstWhere((g) => g.id == id).rows)
      if (r.searchable) r.title!,
  ];

  List<String> found(String query) => <String>[
    for (final (ZtSettingsGroup g, int i) in ztSearchSettings(groups, query))
      '${g.id}: ${g.rows[i].title}',
  ];

  testWidgets('eight groups, in order, and no setting lost in the move', (
    WidgetTester tester,
  ) async {
    // The lists that only show once they hold something.
    _Settings.initial = const BrowserSettings(
      allowedSites: <String>['a.example'],
      javascriptOff: <String>['b.example'],
      autoClearCookies: true,
      keepSignedIn: <String>['c.example'],
    );
    await pump(tester);

    expect(
      <String>[for (final ZtSettingsGroup g in groups) g.title],
      <String>[
        'General',
        'Blocking and protection',
        'Sites',
        'Private tabs',
        'Pages',
        'Start page and gestures',
        'Downloads',
        'Tabs and history',
      ],
    );
    expect(titles('general'), <String>[
      'Default browser',
      'Search engine',
      'Search suggestions',
      'Password manager',
    ]);
    expect(titles('blocking'), <String>[
      'Privacy report',
      'Block trackers and ads',
      'Hide cookie banners and ad boxes',
      'Remove tracking from links',
      'Warn about dangerous sites',
      'Fingerprinting protection',
      'Browser identity',
      'HTTPS-only',
      'Encrypted DNS',
      'Blocklist updates',
      'Your block rules',
    ]);
    expect(titles('sites'), <String>[
      'Site permissions',
      'Sites without protection',
      'JavaScript off',
      'Clear cookies and site data',
      'Clear cookies when tabs close',
      'Kept signed in',
    ]);
    expect(titles('private'), <String>[
      'Lock private tabs',
      'Block screenshots',
      'Hide from recent apps',
    ]);
    expect(titles('pages'), <String>[
      'Text size',
      'Dark pages',
      'Translation languages',
      'Scripts',
      'Keep playing in the background',
    ]);
    expect(titles('start'), <String>[
      'Shortcuts',
      'Show most visited sites',
      'Swipe to switch tabs',
      'Pull down to reload',
    ]);
    expect(titles('downloads'), <String>[
      'Ask before downloading',
      'Download on Wi-Fi only',
      'Downloads at the same time',
      'Save downloads to',
      'Delete old downloads',
    ]);
    expect(titles('tabs'), <String>['Close unused tabs', 'Keep history']);
    // 40 settings, as before the move, plus two notes that are not
    // settings ("Always on", "Open-source credits").
    expect(
      <int>[
        for (final ZtSettingsGroup g in groups) titles(g.id).length,
      ].fold(0, (int a, int b) => a + b),
      40,
    );
    expect(find.text('Always on', skipOffstage: false), findsOneWidget);
    expect(
      find.text('Open-source credits', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('each group says its state in one line, and follows it', (
    WidgetTester tester,
  ) async {
    await pump(tester);
    String summary(String id) => groups.firstWhere((g) => g.id == id).summary!;
    expect(summary('blocking'), 'Trackers and ads blocked');
    expect(summary('private'), 'Not locked');
    expect(summary('pages'), 'Text size 100%');
    expect(summary('start'), 'Shortcuts: 0');
    expect(summary('downloads'), isNotEmpty);
    expect(summary('tabs'), isNotEmpty);
    expect(summary('general'), isNotEmpty);

    // Turning tracker blocking off on the page changes the line.
    await tester.ensureVisible(find.text('Block trackers and ads'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Block trackers and ads'));
    await tester.pumpAndSettle();
    expect(container.read(_settingsProvider).blockTrackers, isFalse);
    expect(summary('blocking'), 'Tracker blocking is off');

    // Every row sits inside the screen, under its group.
    final double top = tester
        .getRect(find.byKey(const ValueKey<String>('group-blocking')))
        .bottom;
    final Rect row = tester.getRect(
      find.widgetWithText(SwitchListTile, 'Block trackers and ads'),
    );
    expect(row.left, 0);
    expect(row.right, 412);
    expect(row.top, greaterThanOrEqualTo(top));
  });

  testWidgets('search finds rows by name, by other words and by group', (
    WidgetTester tester,
  ) async {
    await pump(tester);
    expect(found('cookies').first, startsWith('sites: Clear cookies'));
    expect(found('adblock'), contains('blocking: Block trackers and ads'));
    expect(found('fingerprint'), <String>[
      'blocking: Fingerprinting protection',
      'private: Lock private tabs',
    ]);
    expect(found('zoom'), <String>['pages: Text size']);
    expect(found('wi-fi'), <String>['downloads: Download on Wi-Fi only']);
    expect(found('downloads').length, greaterThanOrEqualTo(5));
    expect(found('duckduckgo'), <String>['general: Search engine']);
    expect(found('nonsense words'), isEmpty);
  });

  testWidgets('Hebrew: names, search words, and a small phone at 200% text', (
    WidgetTester tester,
  ) async {
    await pump(
      tester,
      locale: 'he',
      screen: const Size(320, 480),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(groups.first.title, 'כללי');
    expect(groups[1].title, 'חסימה והגנה');
    for (final ZtSettingsGroup g in groups) {
      expect(g.title, isNot(matches(RegExp('[A-Za-z]'))), reason: g.id);
      expect(g.summary, isNotEmpty, reason: g.id);
    }
    expect(found('עוגיות'), isNotEmpty);
    expect(found('פרסומות'), isNotEmpty);
    expect(found('טביעת אצבע'), contains(startsWith('private:')));
    // Right to left: a switch sits at the left edge.
    final Finder tile = find.byType(SwitchListTile).first;
    final Offset toggle = tester.getCenter(
      find.descendant(of: tile, matching: find.byType(Switch)),
    );
    expect(toggle.dx, lessThan(160));
  });
}
