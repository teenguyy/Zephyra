import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Key/value store for secrets. The real app uses the platform keystore
/// (Android Keystore / iOS Keychain) via flutter_secure_storage; tests can
/// pass an in-memory version.
abstract class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SecureSecretStore implements SecretStore {
  final _s = const FlutterSecureStorage();
  @override
  Future<String?> read(String key) => _s.read(key: key);
  @override
  Future<void> write(String key, String value) => _s.write(key: key, value: value);
  @override
  Future<void> delete(String key) => _s.delete(key: key);
}

class MemorySecretStore implements SecretStore {
  final Map<String, String> data = {};
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> write(String key, String value) async => data[key] = value;
  @override
  Future<void> delete(String key) async => data.remove(key);
}

/// Local app lock: a 4–6 digit PIN (only a salted, stretched SHA-256 hash is
/// stored, in secure storage) plus optional fingerprint / face unlock.
/// No accounts, nothing leaves the phone.
class AppLock extends ChangeNotifier {
  final SecretStore store;
  final LocalAuthentication? _auth;
  AppLock({SecretStore? store, LocalAuthentication? auth, bool useBiometricPlugin = true})
      : store = store ?? SecureSecretStore(),
        _auth = useBiometricPlugin ? (auth ?? LocalAuthentication()) : null;

  static const _kHash = 'zephyra_pin_hash';
  static const _kSalt = 'zephyra_pin_salt';
  static const _iterations = 10000;
  static const maxAttempts = 5;
  static const lockoutFor = Duration(seconds: 30);

  /// Relock if the app was in the background longer than this.
  static const relockAfter = Duration(seconds: 30);

  bool enabled = false; // lock on/off (SharedPreferences)
  bool biometricsEnabled = false;
  bool onboarded = false; // first-run PIN prompt has been answered
  bool hasPin = false;
  bool biometricsAvailable = false;
  bool unlocked = false;

  int _failed = 0;
  DateTime? _blockedUntil;
  DateTime? _backgroundedAt;

  /// Whether the lock screen should be shown right now.
  bool get needsUnlock => enabled && hasPin && !unlocked;

  /// First run: offer to set a PIN.
  bool get needsSetup => !onboarded;

  Duration? blockedFor(DateTime now) {
    final u = _blockedUntil;
    if (u == null || !now.isBefore(u)) return null;
    return u.difference(now);
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    enabled = p.getBool('lockEnabled') ?? false;
    biometricsEnabled = p.getBool('lockBiometrics') ?? false;
    onboarded = p.getBool('lockOnboarded') ?? false;
    try {
      hasPin = (await store.read(_kHash)) != null;
    } catch (_) {
      hasPin = false; // keystore unavailable: fail open is not allowed, so disable lock
      enabled = false;
    }
    if (!hasPin) enabled = false;
    biometricsAvailable = await _checkBiometrics();
    unlocked = !needsUnlock;
    notifyListeners();
  }

  Future<bool> _checkBiometrics() async {
    final a = _auth;
    if (a == null) return false;
    try {
      return await a.isDeviceSupported() && await a.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  static bool validPin(String pin) => RegExp(r'^\d{4,6}$').hasMatch(pin);

  static String hashPin(String pin, List<int> salt) {
    var digest = sha256.convert([...salt, ...utf8.encode(pin)]).bytes;
    for (var i = 1; i < _iterations; i++) {
      digest = sha256.convert([...digest, ...salt]).bytes;
    }
    return base64Encode(digest);
  }

  /// Hashing runs in a background isolate so the PIN pad never stutters.
  static Future<String> _hashAsync(String pin, List<int> salt) => compute(_hashEntry, (pin, salt));
  static String _hashEntry((String, List<int>) a) => hashPin(a.$1, a.$2);

  Future<void> setPin(String pin) async {
    if (!validPin(pin)) throw ArgumentError('PIN must be 4–6 digits');
    final rng = Random.secure();
    final salt = List<int>.generate(16, (_) => rng.nextInt(256));
    await store.write(_kSalt, base64Encode(salt));
    await store.write(_kHash, await _hashAsync(pin, salt));
    hasPin = true;
    enabled = true;
    unlocked = true;
    await _markOnboarded();
    await _save();
    notifyListeners();
  }

  /// First-run "Not now": no PIN, lock stays off (can be enabled in Settings).
  Future<void> skipSetup() async {
    await _markOnboarded();
    notifyListeners();
  }

  Future<bool> checkPin(String pin, {DateTime? now}) async {
    final t = now ?? DateTime.now();
    if (blockedFor(t) != null) return false;
    final salt = await store.read(_kSalt);
    final hash = await store.read(_kHash);
    if (salt == null || hash == null) return false;
    final ok = _constEq(await _hashAsync(pin, base64Decode(salt)), hash);
    if (ok) {
      _failed = 0;
      _blockedUntil = null;
    } else if (++_failed >= maxAttempts) {
      _failed = 0;
      _blockedUntil = t.add(lockoutFor);
    }
    notifyListeners();
    return ok;
  }

  Future<bool> unlockWithPin(String pin) async {
    final ok = await checkPin(pin);
    if (ok) {
      unlocked = true;
      notifyListeners();
    }
    return ok;
  }

  Future<bool> unlockWithBiometrics() async {
    final a = _auth;
    if (a == null || !biometricsEnabled || !biometricsAvailable) return false;
    try {
      final ok = await a.authenticate(
        localizedReason: 'Unlock ZEPHYRA',
        biometricOnly: true,
      );
      if (ok) {
        unlocked = true;
        _failed = 0;
        notifyListeners();
      }
      return ok;
    } catch (_) {
      return false;
    }
  }

  Future<void> setEnabled(bool v) async {
    if (v && !hasPin) return; // the UI asks for a PIN first via setPin
    enabled = v;
    unlocked = true;
    await _save();
    notifyListeners();
  }

  /// Turning the lock off also forgets the PIN.
  Future<void> disable() async {
    await store.delete(_kHash);
    await store.delete(_kSalt);
    hasPin = false;
    enabled = false;
    biometricsEnabled = false;
    unlocked = true;
    await _save();
    notifyListeners();
  }

  Future<void> setBiometrics(bool v) async {
    biometricsEnabled = v && biometricsAvailable;
    await _save();
    notifyListeners();
  }

  // ---- app lifecycle ----
  void onBackground(DateTime now) => _backgroundedAt = now;

  void onForeground(DateTime now) {
    final b = _backgroundedAt;
    _backgroundedAt = null;
    if (b != null && enabled && hasPin && now.difference(b) >= relockAfter) {
      unlocked = false;
      notifyListeners();
    }
  }

  Future<void> _markOnboarded() async {
    onboarded = true;
    (await SharedPreferences.getInstance()).setBool('lockOnboarded', true);
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setBool('lockEnabled', enabled);
    await p.setBool('lockBiometrics', biometricsEnabled);
  }

  static bool _constEq(String a, String b) {
    if (a.length != b.length) return false;
    var r = 0;
    for (var i = 0; i < a.length; i++) {
      r |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return r == 0;
  }
}
