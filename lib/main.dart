import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:zero_trust_core/zero_trust_core.dart';
import 'package:zerotrust_browser/app/app_gate.dart';
import 'package:zerotrust_browser/app/browser_config.dart';
import 'package:zerotrust_browser/app/language.dart';
import 'package:zerotrust_browser/l10n/l10n.dart';

Future<void> main() => ztRunApp(
  config: browserAppConfig,
  beforeStart: () async {
    // First, before anything else: move the browser's old language choice
    // into the core setting, so the language preload below reads it.
    await migrateBrowserLanguage();
    _addLicenses();
    await dotenv.load(fileName: '.env');
  },
  server: () => ZtServer.fromEnv(dotenv.env),
  app: const ZeroTrustBrowserApp(),
);

void _addLicenses() {
  // Shown under Settings > Open-source licences.
  LicenseRegistry.addLicense(
    () => Stream<LicenseEntry>.value(
      const LicenseEntryWithLineBreaks(
        <String>['EasyList, EasyPrivacy and EasyList Cookie List'],
        '''
The tracker, ad and cookie-banner lists come from EasyList, EasyPrivacy and
the EasyList Cookie List (https://easylist.to) by The EasyList authors, used
under the Creative Commons Attribution-ShareAlike 3.0 licence
(https://creativecommons.org/licenses/by-sa/3.0/). ZT Browser keeps only the
rules that block whole host names and the element-hiding rules written as
plain CSS.''',
      ),
    ),
  );
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(<String>[
      'Readability.js',
    ], await rootBundle.loadString('assets/reader/LICENSE'));
  });
  LicenseRegistry.addLicense(
    () => Stream<LicenseEntry>.value(
      const LicenseEntryWithLineBreaks(
        <String>['ZXing Android Embedded'],
        '''
QR code scanning uses ZXing ("Zebra Crossing") and ZXing Android Embedded
(https://github.com/journeyapps/zxing-android-embedded), licensed under the
Apache License, Version 2.0 (https://www.apache.org/licenses/LICENSE-2.0).''',
      ),
    ),
  );
}

class ZeroTrustBrowserApp extends StatelessWidget {
  const ZeroTrustBrowserApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Touches anywhere count as activity for auto-lock (ZtAppFrame).
    return const ZtAppFrame(
      // On-device task switcher label; the store name is Zero-Trust Browser.
      title: 'ZT Browser',
      localizationsDelegates: [AppL10n.delegate],
      home: AppGate(),
    );
  }
}
