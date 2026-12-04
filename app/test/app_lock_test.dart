import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zephyra_app/app_lock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MemorySecretStore store;
  late AppLock lock;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = MemorySecretStore();
    lock = AppLock(store: store, useBiometricPlugin: false);
    await lock.load();
  });

  test('first run asks for setup and is not locked', () {
    expect(lock.needsSetup, isTrue);
    expect(lock.needsUnlock, isFalse);
  });

  test('validPin accepts 4 to 6 digits only', () {
    expect(AppLock.validPin('1234'), isTrue);
    expect(AppLock.validPin('123456'), isTrue);
    expect(AppLock.validPin('123'), isFalse);
    expect(AppLock.validPin('1234567'), isFalse);
    expect(AppLock.validPin('12a4'), isFalse);
  });

  test('the PIN is never stored in plain text', () async {
    await lock.setPin('4821');
    for (final v in store.data.values) {
      expect(v.contains('4821'), isFalse);
    }
    expect(store.data.length, 2); // salt + hash
  });

  test('correct PIN unlocks after relaunch, wrong PIN does not', () async {
    await lock.setPin('4821');
    final again = AppLock(store: store, useBiometricPlugin: false);
    await again.load();
    expect(again.needsSetup, isFalse);
    expect(again.needsUnlock, isTrue);
    expect(await again.unlockWithPin('0000'), isFalse);
    expect(again.needsUnlock, isTrue);
    expect(await again.unlockWithPin('4821'), isTrue);
    expect(again.needsUnlock, isFalse);
  });

  test('five wrong tries block for 30 s', () async {
    await lock.setPin('4821');
    final t = DateTime(2026, 1, 1, 12);
    for (var i = 0; i < AppLock.maxAttempts; i++) {
      expect(await lock.checkPin('1111', now: t), isFalse);
    }
    expect(lock.blockedFor(t), isNotNull);
    expect(await lock.checkPin('4821', now: t.add(const Duration(seconds: 10))), isFalse);
    expect(await lock.checkPin('4821', now: t.add(const Duration(seconds: 31))), isTrue);
  });

  test('relocks only after 30 s in the background', () async {
    await lock.setPin('4821');
    final t = DateTime(2026, 1, 1, 12);
    lock.onBackground(t);
    lock.onForeground(t.add(const Duration(seconds: 5)));
    expect(lock.needsUnlock, isFalse);
    lock.onBackground(t);
    lock.onForeground(t.add(const Duration(seconds: 31)));
    expect(lock.needsUnlock, isTrue);
  });

  test('disabling forgets the PIN', () async {
    await lock.setPin('4821');
    await lock.disable();
    expect(store.data, isEmpty);
    expect(lock.enabled, isFalse);
    expect(lock.needsUnlock, isFalse);
  });

  test('biometrics cannot be enabled when the phone has none', () async {
    await lock.setPin('4821');
    await lock.setBiometrics(true);
    expect(lock.biometricsEnabled, isFalse);
  });
}
