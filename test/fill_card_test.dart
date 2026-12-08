import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zero_trust_core/zero_trust_core.dart';
import 'package:zerotrust_browser/browser/tabs.dart';
import 'package:zerotrust_browser/engine/engine.dart';
import 'package:zerotrust_browser/l10n/l10n.dart';
import 'package:zerotrust_browser/pages/fill_card_bar.dart';

/// "Fill card": an https page has payment card fields, ZT Wallet hands a
/// card over, and the browser types it into the page.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const MethodChannel channel = MethodChannel('test/fill_card_engine');
  late List<MethodCall> calls;
  late Object? answer;

  setUp(() {
    calls = <MethodCall>[];
    answer = 'filled';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
          calls.add(call);
          return switch (call.method) {
            'fillCard' => answer,
            'walletInstalled' => true,
            _ => null,
          };
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('a payment form offers Fill card before Fill code', () {
    // A checkout's "Security code" box also reads as a one-time code field.
    expect(chooseFillBar(card: true, code: true), FillBarKind.card);
    expect(chooseFillBar(card: true, code: false), FillBarKind.card);
    // A sign-in page, or a card bar the user closed.
    expect(chooseFillBar(card: false, code: true), FillBarKind.code);
    expect(chooseFillBar(card: false, code: false), isNull);
  });

  test('every engine answer has a result; unknown ones are unavailable', () {
    expect(FillCardResult.parse('filled'), FillCardResult.filled);
    expect(FillCardResult.parse('missing'), FillCardResult.missing);
    expect(FillCardResult.parse('canceled'), FillCardResult.canceled);
    expect(FillCardResult.parse('invalid'), FillCardResult.invalid);
    expect(FillCardResult.parse('moved'), FillCardResult.moved);
    expect(FillCardResult.parse('noField'), FillCardResult.noField);
    expect(FillCardResult.parse('insecure'), FillCardResult.insecure);
    // An engine without Fill card (or off Android) answers nothing.
    expect(FillCardResult.parse(null), FillCardResult.unavailable);
  });

  test('without the engine method, ZT Wallet counts as missing', () async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    final BrowserEngine engine = BrowserEngine(channel);
    expect(await engine.walletInstalled(), isFalse);
    expect(await engine.fillCard('t1'), FillCardResult.unavailable);
  });

  test('the page state says when card fields are showing', () {
    const BrowserTab tab = BrowserTab(id: 't1', private: false);
    expect(tab.cardField, isFalse);
    expect(tab.copyWith(cardField: true).cardField, isTrue);
    expect(tab.copyWith(cardField: true).copyWith().cardField, isTrue);
  });

  Future<List<String>> pump(
    WidgetTester tester, {
    String locale = 'en',
    double width = 412,
  }) async {
    final List<String> closed = <String>[];
    tester.view.physicalSize = Size(width, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          browserEngineProvider.overrideWithValue(BrowserEngine(channel)),
        ],
        child: MaterialApp(
          locale: Locale(locale),
          theme: ZtTheme.dark(accent: const Color(0xFFF97316)),
          localizationsDelegates: AppL10n.localizationsDelegates,
          supportedLocales: AppL10n.supportedLocales,
          home: Scaffold(
            body: Column(
              children: <Widget>[
                const Expanded(child: SizedBox()),
                FillCardBar(
                  tab: const BrowserTab(
                    id: 't1',
                    private: false,
                    url: 'https://shop.example.com/checkout',
                    secure: true,
                    cardField: true,
                  ),
                  onClose: () => closed.add('t1'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return closed;
  }

  testWidgets('the bar sits at the bottom with its button on screen', (
    tester,
  ) async {
    await pump(tester);
    final Rect bar = tester.getRect(find.byType(FillCardBar));
    expect(bar.bottom, 915);
    expect(bar.height, 48);
    final Rect text = tester.getRect(
      find.text('This page asks for a payment card'),
    );
    final Rect button = tester.getRect(
      find.widgetWithText(TextButton, 'Fill card'),
    );
    final Rect close = tester.getRect(find.byTooltip('Close'));
    expect(button.width, greaterThan(40));
    // Text, then the button, then close, all in the bar's row.
    expect(text.right, lessThanOrEqualTo(button.left));
    expect(button.right, lessThanOrEqualTo(close.left));
    expect(close.right, lessThanOrEqualTo(412));
    for (final Rect r in <Rect>[text, button, close]) {
      expect(r.top, greaterThanOrEqualTo(bar.top));
      expect(r.bottom, lessThanOrEqualTo(bar.bottom));
    }
  });

  testWidgets('Fill card asks the engine for this tab and says to check', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Fill card'));
    await tester.pumpAndSettle();
    final MethodCall call = calls.singleWhere(
      (MethodCall c) => c.method == 'fillCard',
    );
    expect(call.arguments, <String, Object?>{'tabId': 't1'});
    expect(
      find.text('Card filled in. Check the details before you pay.'),
      findsOneWidget,
    );
  });

  testWidgets('closing ZT Wallet without a card says nothing', (tester) async {
    answer = 'canceled';
    await pump(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Fill card'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('a page that is not https is refused', (tester) async {
    answer = 'insecure';
    await pump(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Fill card'));
    await tester.pumpAndSettle();
    expect(
      find.text('Cards are only filled on secure (https) pages'),
      findsOneWidget,
    );
  });

  testWidgets('close hides the bar for the page', (tester) async {
    final List<String> closed = await pump(tester);
    await tester.tap(find.byTooltip('Close'));
    expect(closed, <String>['t1']);
  });

  testWidgets('in Hebrew on a narrow phone the bar still fits', (tester) async {
    await pump(tester, locale: 'he', width: 320);
    final Rect button = tester.getRect(
      find.widgetWithText(TextButton, 'מילוי כרטיס'),
    );
    final Rect text = tester.getRect(find.text('הדף מבקש כרטיס תשלום'));
    expect(button.left, greaterThanOrEqualTo(0));
    expect(button.width, greaterThan(40));
    // Right to left: the text is right of the button.
    expect(text.left, greaterThanOrEqualTo(button.right));
    expect(tester.takeException(), isNull);
  });

  test('every result but canceled has a message in both languages', () async {
    for (final String code in <String>['en', 'he']) {
      final AppL10n l = await AppL10n.delegate.load(Locale(code));
      for (final FillCardResult r in FillCardResult.values) {
        final String? text = fillCardMessage(l, r);
        if (r == FillCardResult.canceled) {
          expect(text, isNull);
        } else {
          expect(text, isNotEmpty, reason: '$code $r');
        }
      }
    }
  });
}
