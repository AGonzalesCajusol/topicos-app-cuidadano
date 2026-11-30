import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:topicos_ciudadano/core/network/api_client.dart';
import 'package:topicos_ciudadano/core/network/api_exception.dart';

void main() {
  late ApiClient api;

  ApiClient createApi(
    Future<http.Response> Function(http.Request) handler, {
    Duration timeout = const Duration(seconds: 1),
  }) {
    return ApiClient(
      client: MockClient(handler),
      baseUri: Uri.parse('https://example.com/api/v1/ciudadano'),
      timeout: timeout,
    );
  }

  tearDown(() {
    api.close();
  });

  test('GET uses correct URL and authorization header', () async {
    api = createApi((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/v1/ciudadano/perfil');
      expect(request.headers['authorization'], 'Bearer test-token');
      expect(request.headers['accept'], 'application/json');

      return http.Response('{"success":true}', 200);
    });

    final result = await api.get('perfil', token: 'test-token');

    expect(result['success'], true);
  });

  test('POST sends JSON data', () async {
    api = createApi((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/ciudadano/login');
      expect(jsonDecode(request.body)['email'], 'test@example.com');

      return http.Response('{"success":true}', 200);
    });

    final result = await api.post('login', body: {'email': 'test@example.com'});

    expect(result['success'], true);
  });

  test('HTTP 201 is accepted', () async {
    api = createApi((request) async {
      return http.Response('{"success":true}', 201);
    });

    expect((await api.post('register'))['success'], true);
  });

  test('HTTP 422 preserves validation errors', () async {
    api = createApi((request) async {
      return http.Response(
        jsonEncode({
          'message': 'Datos incorrectos.',
          'errors': {
            'email': ['Correo inválido.'],
          },
        }),
        422,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    await expectLater(
      api.post('register'),
      throwsA(
        isA<ApiException>()
            .having((e) => e.type, 'type', ApiErrorType.validation)
            .having((e) => e.errors['email'], 'errors', ['Correo inválido.']),
      ),
    );
  });

  for (final entry in {
    401: ApiErrorType.unauthorized,
    403: ApiErrorType.forbidden,
    404: ApiErrorType.notFound,
    429: ApiErrorType.rateLimited,
    500: ApiErrorType.server,
  }.entries) {
    test('HTTP ${entry.key} is handled correctly', () async {
      api = createApi((request) async {
        return http.Response('{"message":"Error"}', entry.key);
      });

      await expectLater(
        api.get('perfil'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.type, 'type', entry.value)
              .having((e) => e.statusCode, 'status', entry.key),
        ),
      );
    });
  }

  test('HTTP 409 preserves conflict code', () async {
    api = createApi((request) async {
      return http.Response(
        jsonEncode({
          'success': false,
          'message': 'Tu zona cambió.',
          'code': 'zone_changed',
        }),
        409,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    await expectLater(
      api.post('zonas/confirmar'),
      throwsA(
        isA<ApiException>()
            .having((error) => error.type, 'type', ApiErrorType.conflict)
            .having((error) => error.code, 'code', 'zone_changed')
            .having((error) => error.message, 'message', 'Tu zona cambió.'),
      ),
    );
  });

  test('invalid JSON response is rejected', () async {
    api = createApi((request) async {
      return http.Response('<html>Error</html>', 200);
    });

    await expectLater(
      api.get('perfil'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.type,
          'type',
          ApiErrorType.invalidResponse,
        ),
      ),
    );
  });

  test('connection failure is handled', () async {
    api = createApi((request) async {
      throw http.ClientException('Connection error');
    });

    await expectLater(
      api.get('perfil'),
      throwsA(
        isA<ApiException>().having(
          (e) => e.type,
          'type',
          ApiErrorType.connection,
        ),
      ),
    );
  });

  test('request timeout is handled', () async {
    api = createApi(
      (request) => Completer<http.Response>().future,
      timeout: const Duration(milliseconds: 10),
    );

    await expectLater(
      api.get('perfil'),
      throwsA(
        isA<ApiException>().having((e) => e.type, 'type', ApiErrorType.timeout),
      ),
    );
  });

  test('query parameters are encoded correctly', () async {
    api = createApi((request) async {
      expect(request.url.queryParameters['month'], '11');
      expect(request.url.queryParameters['year'], '2026');

      return http.Response('{"success":true}', 200);
    });

    await api.get(
      'programaciones',
      queryParameters: {'month': '11', 'year': '2026'},
    );
  });

  test('external endpoints are rejected', () async {
    api = createApi((request) async {
      fail('An external request must not be sent.');
    });

    await expectLater(
      api.get('https://external.example.com'),
      throwsArgumentError,
    );
  });
}
