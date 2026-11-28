import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class SecureStore {
  Future<String?> read({required String key});
  Future<void> write({required String key, required String value});
  Future<void> delete({required String key});
}

class FlutterSecureStore implements SecureStore {
  FlutterSecureStore({FlutterSecureStorage? storage}) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read({required String key}) => _storage.read(key: key);

  @override
  Future<void> write({required String key, required String value}) => _storage.write(key: key, value: value);

  @override
  Future<void> delete({required String key}) => _storage.delete(key: key);
}

class CitizenStorage {
  CitizenStorage({SecureStore? store}) : _store = store ?? FlutterSecureStore();

  static const accessTokenKey = 'citizen_access_token';
  static const profileKey = 'citizen_profile';

  final SecureStore _store;

  Future<void> saveAccessToken(String token) => _store.write(key: accessTokenKey, value: token);

  Future<String?> getAccessToken() => _store.read(key: accessTokenKey);

  Future<void> deleteAccessToken() => _store.delete(key: accessTokenKey);

  Future<void> saveProfile(Map<String, dynamic> profile) => _store.write(
        key: profileKey,
        value: jsonEncode(profile),
      );

  Future<Map<String, dynamic>?> getProfile() async {
    final value = await _store.read(key: profileKey);
    if (value == null || value.isEmpty) return null;
    final decoded = jsonDecode(value);
    return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
  }

  Future<void> deleteProfile() => _store.delete(key: profileKey);

  Future<void> clearSession() async {
    await Future.wait([deleteAccessToken(), deleteProfile()]);
  }
}
