import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Small secrets the phone keeps: the crew session, the app-lock PIN hash and
/// the phone's id. On the phone it is the Android keystore-backed secure
/// storage (the master prompt's rule); tests use [MemoryKeyStore].
abstract class KeyStore {
  Future<String?> read(String key);

  /// Writes [value], or removes the key when it is null.
  Future<void> write(String key, String? value);
}

class SecureKeyStore implements KeyStore {
  const SecureKeyStore();
  static const _storage = FlutterSecureStorage();

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String? value) =>
      value == null ? _storage.delete(key: key) : _storage.write(key: key, value: value);
}

class MemoryKeyStore implements KeyStore {
  final Map<String, String> data;
  MemoryKeyStore([Map<String, String>? data]) : data = data ?? {};

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String? value) async {
    if (value == null) {
      data.remove(key);
    } else {
      data[key] = value;
    }
  }
}
