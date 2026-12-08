import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerotrust_browser/browser/private_lock.dart';

void main() {
  group('asking for the lock when the person comes back', () {
    late ProviderContainer container;
    late PrivateLock lock;

    setUp(() {
      container = ProviderContainer();
      addTearDown(container.dispose);
      lock = container.read(privateLockProvider.notifier);
    });

    test('nothing to ask while private tabs were never locked', () {
      expect(lock.takeAskOnReturn(), isFalse);
    });

    test('asks once after a lock, not again until the next lock', () {
      lock.lock();
      expect(container.read(privateLockProvider), isTrue);
      expect(lock.takeAskOnReturn(), isTrue);
      // The prompt was closed: coming back again leaves the Unlock button.
      expect(lock.takeAskOnReturn(), isFalse);
      expect(container.read(privateLockProvider), isTrue);
      // Leaving the app again asks again.
      lock.lock();
      expect(lock.takeAskOnReturn(), isTrue);
    });

    test('does not ask once the private tabs are all closed', () {
      lock.lock();
      lock.reset();
      expect(container.read(privateLockProvider), isFalse);
      expect(lock.takeAskOnReturn(), isFalse);
    });
  });
}
