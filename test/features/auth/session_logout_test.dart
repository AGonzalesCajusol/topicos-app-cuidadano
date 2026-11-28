import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:topicos_ciudadano/core/auth/citizen_session_manager.dart';
import 'package:topicos_ciudadano/core/config/api_config.dart';
import 'package:topicos_ciudadano/core/network/citizen_api_client.dart';
import 'package:topicos_ciudadano/core/storage/citizen_storage.dart';
import 'package:topicos_ciudadano/features/auth/repositories/citizen_auth_repository.dart';

class _Store implements SecureStore {
  final values = <String, String>{CitizenStorage.accessTokenKey: 'token', CitizenStorage.profileKey: jsonEncode({'id': 1})};

  @override
  Future<void> delete({required String key}) async => values.remove(key);

  @override
  Future<String?> read({required String key}) async => values[key];

  @override
  Future<void> write({required String key, required String value}) async => values[key] = value;
}

void main() {
  test('logout notifica una sola expiración y limpia la sesión Citizen', () async {
    final store = _Store();
    final storage = CitizenStorage(store: store);
    final manager = CitizenSessionManager(storage: storage);
    var notifications = 0;
    manager.addListener(() => notifications++);
    final repository = CitizenAuthRepositoryImpl(
      apiClient: CitizenApiClient(
        config: const ApiConfig(baseUrl: 'https://example.test'),
        storage: storage,
        client: MockClient((_) async => Response('{}', 200)),
      ),
      storage: storage,
      sessionManager: manager,
    );

    await repository.logout();

    expect(store.values, isEmpty);
    expect(manager.sessionExpired, isTrue);
    expect(notifications, 1);
  });
}
