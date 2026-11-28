import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:topicos_ciudadano/core/config/api_config.dart';
import 'package:topicos_ciudadano/core/auth/citizen_session_manager.dart';
import 'package:topicos_ciudadano/core/errors/api_exception.dart';
import 'package:topicos_ciudadano/core/errors/json_contract_exception.dart';
import 'package:topicos_ciudadano/core/network/citizen_api_client.dart';
import 'package:topicos_ciudadano/core/network/api_response.dart';
import 'package:topicos_ciudadano/core/storage/citizen_storage.dart';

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

void main() {
  group('CitizenStorage', () {
    test('guarda, lee y elimina token y perfil con claves ciudadanas', () async {
      final store = _MemoryStore();
      final storage = CitizenStorage(store: store);

      await storage.saveAccessToken('token-seguro');
      await storage.saveProfile({'id': 7, 'name': 'Ana'});

      expect(await storage.getAccessToken(), 'token-seguro');
      expect(await storage.getProfile(), {'id': 7, 'name': 'Ana'});
      expect(store.values.keys, containsAll([CitizenStorage.accessTokenKey, CitizenStorage.profileKey]));

      await storage.clearSession();
      expect(await storage.getAccessToken(), isNull);
      expect(await storage.getProfile(), isNull);
    });
  });

  group('ApiConfig', () {
    test('construye el prefijo ciudadano una sola vez', () {
      final hostConfig = ApiConfig(baseUrl: 'https://example.test/');
      final prefixedConfig = ApiConfig(baseUrl: 'https://example.test/api/v1/ciudadano');

      expect(hostConfig.buildUri('/perfil').toString(), 'https://example.test/api/v1/ciudadano/perfil');
      expect(prefixedConfig.buildUri('perfil').toString(), 'https://example.test/api/v1/ciudadano/perfil');
      expect(hostConfig.buildUri('/historial', queryParameters: {'page': 2}).query, 'page=2');
    });

    test('valida URL vacía, HTTP en release y HTTPS válido', () {
      expect(const ApiConfig(baseUrl: '').validationError(release: true), isNotNull);
      expect(const ApiConfig(baseUrl: 'http://example.test', allowInsecureHttp: true).validationError(release: true), isNotNull);
      expect(const ApiConfig(baseUrl: 'http://example.test').validationError(release: false), isNotNull);
      expect(const ApiConfig(baseUrl: 'http://example.test', allowInsecureHttp: true).validationError(release: false), isNull);
      expect(const ApiConfig(baseUrl: 'https://example.test').validationError(release: true), isNull);
    });
  });

  group('CitizenApiClient', () {
    test('envía JSON, Accept y Bearer cuando existe sesión', () async {
      late http.Request request;
      final client = MockClient((incoming) async {
        request = incoming;
        return http.Response.bytes(utf8.encode('{"success":true,"data":{"ok":true}}'), 200);
      });
      final storage = CitizenStorage(store: _MemoryStore()..values[CitizenStorage.accessTokenKey] = 'abc123');
      final api = CitizenApiClient(config: const ApiConfig(baseUrl: 'https://example.test'), storage: storage, client: client);

      final response = await api.post('/perfil', body: {'name': 'Ana'});

      expect(response.success, isTrue);
      expect(request.url.path, '/api/v1/ciudadano/perfil');
      expect(request.headers[HttpHeaders.acceptHeader], 'application/json');
      expect(request.headers[HttpHeaders.contentTypeHeader], 'application/json');
      expect(request.headers[HttpHeaders.authorizationHeader], 'Bearer abc123');
      expect(jsonDecode(request.body), {'name': 'Ana'});
    });

    test('no envía Bearer sin sesión', () async {
      late http.Request request;
      final api = CitizenApiClient(
        config: const ApiConfig(baseUrl: 'https://example.test'),
        storage: CitizenStorage(store: _MemoryStore()),
        client: MockClient((incoming) async {
          request = incoming;
          return http.Response('{}', 200);
        }),
      );

      await api.get('/perfil');

      expect(request.headers.containsKey(HttpHeaders.authorizationHeader), isFalse);
    });

    test('decodifica respuestas UTF-8 y respuestas paginadas', () async {
      final api = CitizenApiClient(
        config: const ApiConfig(baseUrl: 'https://example.test'),
        storage: CitizenStorage(store: _MemoryStore()),
        client: MockClient((_) async => http.Response.bytes(
              utf8.encode('{"data":[{"id":1}],"meta":{"current_page":1},"links":{"next":null}}'),
              200,
            )),
      );

      final response = await api.get('/historial');
      final paginated = PaginatedResponse<Map<String, dynamic>>.fromJson(response.raw);

      expect(paginated.data.single['id'], 1);
      expect(paginated.meta['current_page'], 1);
    });

    for (final entry in <int, Type>{
      401: UnauthorizedException,
      403: ForbiddenException,
      404: NotFoundException,
      409: ConflictException,
      422: ValidationException,
    }.entries) {
      test('mapea HTTP ${entry.key} a ${entry.value}', () async {
        final api = CitizenApiClient(
          config: const ApiConfig(baseUrl: 'https://example.test'),
          storage: CitizenStorage(store: _MemoryStore()),
          client: MockClient((_) async => http.Response.bytes(
                utf8.encode(
                jsonEncode({'message': 'Mensaje backend', 'errors': {'field': ['Valor invalido']}}),
                ),
                entry.key,
              )),
        );

        await expectLater(
          api.get('/recurso'),
          throwsA(
            isA<ApiException>()
                .having((error) => error.statusCode, 'statusCode', entry.key)
                .having((error) => error.message, 'message', 'Mensaje backend')
                .having((error) => error.errors['field'], 'errors', ['Valor invalido']),
          ),
        );
      });
    }

    test('mapea timeout y error de red', () async {
      final timeoutApi = CitizenApiClient(
        config: const ApiConfig(baseUrl: 'https://example.test'),
        storage: CitizenStorage(store: _MemoryStore()),
        timeout: const Duration(milliseconds: 1),
        client: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 20));
          return http.Response('{}', 200);
        }),
      );
      final networkApi = CitizenApiClient(
        config: const ApiConfig(baseUrl: 'https://example.test'),
        storage: CitizenStorage(store: _MemoryStore()),
        client: MockClient((_) async => throw const SocketException('offline')),
      );

      await expectLater(timeoutApi.get('/timeout'), throwsA(isA<RequestTimeoutException>()));
      await expectLater(networkApi.get('/offline'), throwsA(isA<NetworkException>()));
    });

    test('rechaza JSON inválido en una respuesta exitosa', () async {
      final api = CitizenApiClient(
        config: const ApiConfig(baseUrl: 'https://example.test'),
        storage: CitizenStorage(store: _MemoryStore()),
        client: MockClient((_) async => http.Response('not-json', 200)),
      );

      await expectLater(api.get('/perfil'), throwsA(isA<JsonContractException>()));
    });

    test('401 limpia la sesión una sola vez y 403 no la destruye', () async {
      final store = _MemoryStore()..values[CitizenStorage.accessTokenKey] = 'token';
      final storage = CitizenStorage(store: store);
      final manager = CitizenSessionManager(storage: storage);
      var notifications = 0;
      manager.addListener(() => notifications++);
      final unauthorizedApi = CitizenApiClient(
        config: const ApiConfig(baseUrl: 'https://example.test'),
        storage: storage,
        onUnauthorized: manager.invalidate,
        client: MockClient((_) async => http.Response('{"message":"expired"}', 401)),
      );

      await expectLater(unauthorizedApi.get('/perfil'), throwsA(isA<UnauthorizedException>()));
      await manager.invalidate();
      expect(store.values, isEmpty);
      expect(manager.sessionExpired, isTrue);
      expect(notifications, 1);

      store.values[CitizenStorage.accessTokenKey] = 'valid-token';
      final forbiddenApi = CitizenApiClient(
        config: const ApiConfig(baseUrl: 'https://example.test'),
        storage: storage,
        onUnauthorized: manager.invalidate,
        client: MockClient((_) async => http.Response('{"message":"denied"}', 403)),
      );
      await expectLater(forbiddenApi.get('/perfil'), throwsA(isA<ForbiddenException>()));
      expect(store.values[CitizenStorage.accessTokenKey], 'valid-token');
      expect(notifications, 1);
    });

    test('invalidaciones simultáneas notifican una sola expiración', () async {
      final store = _MemoryStore()..values[CitizenStorage.accessTokenKey] = 'token';
      final manager = CitizenSessionManager(storage: CitizenStorage(store: store));
      var notifications = 0;
      manager.addListener(() => notifications++);

      await Future.wait([manager.invalidate(), manager.invalidate(), manager.invalidate()]);

      expect(notifications, 1);
      expect(store.values, isEmpty);
    });
  });
}
