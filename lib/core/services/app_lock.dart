import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:local_auth/local_auth.dart';

import '../utils/formatters.dart';
import 'key_store.dart';

/// Reopening the app needs the crew member's 4-digit PIN or their
/// fingerprint, when they switched it on in Settings (the master prompt's
/// "app PIN / biometric to reopen"). Only a salted hash of the PIN is kept.
class AppLock {
  final KeyStore keys;
  final LocalAuthentication _auth;
  AppLock(this.keys, [LocalAuthentication? auth]) : _auth = auth ?? LocalAuthentication();

  static const _kPin = 'lock_pin', _kBio = 'lock_biometric';

  Future<bool> get enabled async => (await keys.read(_kPin)) != null;
  Future<bool> get biometricOn async => (await keys.read(_kBio)) == '1';

  static String _hash(String salt, String pin) => sha256.convert(utf8.encode('$salt:$pin')).toString();

  Future<void> setPin(String pin) async {
    final salt = newClientUuid();
    await keys.write(_kPin, '$salt\$${_hash(salt, pin)}');
  }

  Future<bool> checkPin(String pin) async {
    final stored = await keys.read(_kPin);
    if (stored == null) return true;
    final i = stored.indexOf('\$');
    return i > 0 && _hash(stored.substring(0, i), pin) == stored.substring(i + 1);
  }

  Future<void> setBiometric(bool on) => keys.write(_kBio, on ? '1' : null);

  Future<void> disable() async {
    await keys.write(_kPin, null);
    await keys.write(_kBio, null);
  }

  Future<bool> biometricAvailable() async {
    try {
      return await _auth.isDeviceSupported() && await _auth.canCheckBiometrics;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateBiometric(String reason) async {
    try {
      return await _auth.authenticate(localizedReason: reason, biometricOnly: true, persistAcrossBackgrounding: true);
    } catch (_) {
      return false;
    }
  }
}
