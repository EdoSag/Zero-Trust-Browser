import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zero_trust_core/zero_trust_core.dart';
import 'package:zerotrust_browser/browser/privacy_report.dart';
import 'package:zerotrust_browser/browser/tabs.dart';
import 'package:zerotrust_browser/engine/engine.dart';
import 'package:zerotrust_browser/pages/browser_home.dart';
import 'email_links.dart';

/// The shared account gate ([ZtAccountGate]) around the browser, plus what
/// the browser itself does when it locks.
///
/// With an account: sign in, unlock with the password or biometrics,
/// recovery key first. Without one ("Use without an account"): bookmarks,
/// history and settings stay on this device under a key made on the
/// device, and unlock with the device's screen lock or the app passcode.
/// Signing in later offers to move them into the account.
class AppGate extends ConsumerWidget {
  const AppGate({super.key});

  /// The account signed out: the next account on this device starts with
  /// a clean browser.
  void _onSignedOut(WidgetRef ref) {
    ref.read(tabsProvider.notifier).closeEverything().ignore();
    ref.read(browserEngineProvider).clearBrowsingData().ignore();
    // The quick links widget showed that account's links (W13).
    ref.read(browserEngineProvider).setWidgetLinks('[]').ignore();
    // Scripts and what they stored belong to that account too (B41).
    ref.read(browserEngineProvider).clearUserScripts().ignore();
    // Counts not saved yet belong to the account that just left.
    ref.read(privacyReportRecorderProvider).discard();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(vaultControllerProvider, (_, VaultState next) {
      if (next is VaultLocked) {
        // Fullscreen video sits above Flutter: take it down first.
        ref.read(browserEngineProvider).exitFullscreen().ignore();
        // Private tabs never outlive the lock.
        ref.read(tabsProvider.notifier).closeAll(private: true).ignore();
      }
    });
    // Touches count as activity for auto-lock: see ZeroTrustBrowserApp.
    return ZtAccountGate(
      emailRedirectTo: EmailLinks.confirmed,
      passwordResetRedirectTo: EmailLinks.passwordReset,
      onSignedOut: () => _onSignedOut(ref),
      home: (_) => const BrowserHome(),
    );
  }
}
