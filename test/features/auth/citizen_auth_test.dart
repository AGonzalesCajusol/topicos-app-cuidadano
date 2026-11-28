import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:topicos_ciudadano/core/config/api_config.dart';
import 'package:topicos_ciudadano/core/network/citizen_api_client.dart';
import 'package:topicos_ciudadano/core/storage/citizen_storage.dart';
import 'package:topicos_ciudadano/features/auth/models/citizen_auth_model.dart';
import 'package:topicos_ciudadano/features/auth/repositories/citizen_auth_repository.dart';

class _MemoryStore implements SecureStore {
  final values = <String, String>{};

  @override
  Future<void> delete({required String key}) async {
    values.remove(key);
  }

  @override
  Future<String?> read({required String key}) async => values[key];

  @override
  Future<void> write({required String key, required String value}) async => values[key] = value;
}

Map<String, dynamic> _authJson() => {
      'success': true,
      'message': 'OK',
      'token_type': 'Bearer',
      'access_token': 'citizen-token',
      'citizen': {'id': 4, 'dni': '12345678', 'first_name': 'Ana', 'last_name': 'Pérez', 'email': 'ana@example.test'},
    };

CitizenAuthRepositoryImpl _repository({required MockClient client, required _MemoryStore store}) {
  final storage = CitizenStorage(store: store);
  return CitizenAuthRepositoryImpl(
    apiClient: CitizenApiClient(config: const ApiConfig(baseUrl: 'https://example.test'), storage: storage, client: client),
    storage: storage,
  );
}

void main() {
  test('login envía payload Laravel y persiste token y perfil', () async {
    late http.Request request;
    final store = _MemoryStore();
    final repository = _repository(
      store: store,
      client: MockClient((incoming) async {
        request = incoming;
        return http.Response.bytes(utf8.encode(jsonEncode(_authJson())), 200);
      }),
    );

    final auth = await repository.login(email: 'ana@example.test', password: 'secret');

    expect(auth, isA<CitizenAuthModel>());
    expect(request.url.path, '/api/v1/ciudadano/login');
    expect(jsonDecode(request.body), {'email': 'ana@example.test', 'password': 'secret'});
    expect(store.values[CitizenStorage.accessTokenKey], 'citizen-token');
    expect(jsonDecode(store.values[CitizenStorage.profileKey]!), containsPair('dni', '12345678'));
  });

  test('registro usa exactamente los campos exigidos por Laravel', () async {
    late http.Request request;
    final store = _MemoryStore();
    final repository = _repository(
      store: store,
      client: MockClient((incoming) async {
        request = incoming;
        return http.Response.bytes(utf8.encode(jsonEncode(_authJson())), 201);
      }),
    );

    await repository.register(
      dni: '12345678',
      firstName: 'Ana',
      lastName: 'Pérez',
      email: 'ana@example.test',
      password: 'secret',
      passwordConfirmation: 'secret',
    );

    expect(jsonDecode(request.body), {
      'dni': '12345678',
      'first_name': 'Ana',
      'last_name': 'Pérez',
      'email': 'ana@example.test',
      'password': 'secret',
      'password_confirmation': 'secret',
    });
  });

  test('perfil siempre consulta GET /perfil y logout limpia sesión', () async {
    final store = _MemoryStore()
      ..values[CitizenStorage.accessTokenKey] = 'old-token'
      ..values[CitizenStorage.profileKey] = jsonEncode({'id': 1, 'dni': '00000000', 'first_name': 'Viejo', 'last_name': 'Perfil', 'email': 'old@test'});
    final requests = <http.Request>[];
    final repository = _repository(
      store: store,
      client: MockClient((incoming) async {
        requests.add(incoming);
        if (incoming.url.path.endsWith('/perfil')) {
          return http.Response.bytes(utf8.encode(jsonEncode({'success': true, 'data': _authJson()['citizen']})), 200);
        }
        return http.Response('{}', 200);
      }),
    );

    final profile = await repository.getProfile();
    await repository.logout();

    expect(profile.firstName, 'Ana');
    expect(requests.first.url.path, '/api/v1/ciudadano/perfil');
    expect(requests.first.headers['authorization'], 'Bearer old-token');
    expect(store.values, isEmpty);
  });
}
