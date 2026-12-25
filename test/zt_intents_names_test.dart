// The Android code takes the suite's intent names from Zero-Trust-Core's one
// list (bz.zerotrust.core.ZtIntents). The manifest still has to spell them
// out, so this ties every name the app's Android files spell to that list:
// a name can never drift from what the other Zero-Trust apps answer.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

/// Names the browser uses only with itself: none.
const _ownNames = <String>{};

void main() {
  test('the Android code spells no suite name the core does not list', () {
    final known = {...ZtIntents.all.values, ..._ownNames};
    final spelled = RegExp(r'bz\.zerotrust\.[A-Za-z_.]*[A-Za-z_]');
    final unknown = <String>[];
    for (final file in Directory('android/app/src').listSync(recursive: true)) {
      if (file is! File) continue;
      final path = file.path;
      if (!(path.endsWith('.kt') ||
          path.endsWith('.java') ||
          path.endsWith('.xml'))) {
        continue;
      }
      for (final m in spelled.allMatches(file.readAsStringSync())) {
        final name = m[0]!;
        // bz.zerotrust.core is the core's Java package (its classes are
        // imported), not a name sent between apps.
        if (name.startsWith('bz.zerotrust.core.')) continue;
        if (!known.contains(name)) unknown.add('$path: $name');
      }
    }
    expect(unknown, isEmpty);
  });
}
