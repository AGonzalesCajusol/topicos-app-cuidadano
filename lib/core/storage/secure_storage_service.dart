import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class TokenStorage {
  Future<void> saveToken(String token);

  Future<String?> readToken();

  Future<void> deleteToken();
}

class SecureStorageService implements TokenStorage {
  SecureStorageService({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );

  static const _tokenKey = 'topicos_citizen_v2_access_token';

  final FlutterSecureStorage _storage;

  @override
  Future<void> saveToken(String token) async {
    if (token.trim().isEmpty) {
      throw ArgumentError('El token no puede estar vacío.');
    }

    await _storage.write(key: _tokenKey, value: token);
  }

  @override
  Future<String?> readToken() {
    return _storage.read(key: _tokenKey);
  }

  @override
  Future<void> deleteToken() {
    return _storage.delete(key: _tokenKey);
  }
}
