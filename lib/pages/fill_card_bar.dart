import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:zerotrust_browser/browser/tabs.dart';
import 'package:zerotrust_browser/engine/engine.dart';
import 'package:zerotrust_browser/l10n/l10n.dart';

/// "Fill card": ZT Wallet opens, the user picks a payment card (after the
/// fingerprint or password there), and its details go straight into the
/// page's card fields. Says how it went, unless the user closed ZT Wallet
/// without picking.
Future<void> fillCardFromWallet(
  BuildContext context,
  WidgetRef ref,
  BrowserTab tab,
) async {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  final AppL10n l = context.l10n;
  final FillCardResult result = await ref
      .read(browserEngineProvider)
      .fillCard(tab.id);
  final String? text = fillCardMessage(l, result);
  if (text == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// The message for [result], or null when there is nothing to say.
String? fillCardMessage(AppL10n l, FillCardResult result) => switch (result) {
  FillCardResult.filled => l.fillCardFilled,
  FillCardResult.missing => l.fillCardMissing,
  FillCardResult.canceled => null,
  FillCardResult.invalid => l.fillCardInvalid,
  FillCardResult.moved => l.fillCardMoved,
  FillCardResult.noField => l.fillCardNoField,
  FillCardResult.insecure => l.fillCardInsecure,
  FillCardResult.unavailable => l.fillCardUnavailable,
};

/// Above the toolbar while an https page has payment card fields and ZT
/// Wallet is on the phone.
class FillCardBar extends ConsumerWidget {
  const FillCardBar({super.key, required this.tab, required this.onClose});

  final BrowserTab tab;

  /// Hides the bar for this page.
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppL10n l = context.l10n;
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.secondaryContainer,
      child: SizedBox(
        height: 48,
        child: Row(
          children: <Widget>[
            const SizedBox(width: 12),
            Icon(Icons.credit_card, color: scheme.onSecondaryContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l.fillCardAsked,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: scheme.onSecondaryContainer),
              ),
            ),
            TextButton(
              onPressed: () => fillCardFromWallet(context, ref, tab),
              child: Text(l.fillCard),
            ),
            IconButton(
              tooltip: l.close,
              icon: const Icon(Icons.close),
              color: scheme.onSecondaryContainer,
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
  }
}

/// The fill bar shown under a page: one at a time.
enum FillBarKind { card, code }

/// Which fill bar to show when a page has a card form ([card]), a one-time
/// code field ([code]), or what looks like both.
///
/// The card bar goes first: a checkout's "Security code" box (the card's
/// CVV) also reads as a one-time code field, and the code bar would
/// otherwise hide Fill card. Closing the card bar brings the code bar.
FillBarKind? chooseFillBar({required bool card, required bool code}) =>
    card ? FillBarKind.card : (code ? FillBarKind.code : null);
