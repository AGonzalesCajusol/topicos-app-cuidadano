import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:topicos_ciudadano/core/network/api_client.dart';
import 'package:topicos_ciudadano/core/network/api_exception.dart';
import 'package:topicos_ciudadano/features/auth/data/repositories/auth_repository.dart';

Map<String, dynamic> citizenJson({int? zoneId}) {
  return {
    'id': 1,
    'dni': '01234567',
    'first_name': 'Ciudadano',
    'last_name': 'Prueba',
    'full_name': 'Ciudadano Prueba',
    'email': 'ciudadano@example.com',
    'zone_id': zoneId,
  };
}

Map<String, dynamic> authJson({int? zoneId}) {
  return {
    'success': true,
    'message': 'Autenticación exitosa.',
    'token_type': 'Bearer',
    'access_token': '1|test-token',
    'citizen': citizenJson(zoneId: zoneId),
  };
}

http.Response jsonResponse(Map<String, dynamic> data, int status) {
  return http.Response(
    jsonEncode(data),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

void main() {
  AuthRepository createRepository(
    Future<http.Response> Function(http.Request) handler,
  ) {
    final api = ApiClient(
      client: MockClient(handler),
      baseUri: Uri.parse('https://example.com/api/v1/ciudadano'),
    );

    addTearDown(api.close);

    return LaravelAuthRepository(apiClient: api);
  }

  Matcher apiError(ApiErrorType type) {
    return throwsA(
      isA<ApiException>().having((error) => error.type, 'type', type),
    );
  }

  test('register sends correct citizen data', () async {
    final repository = createRepository((request) async {
      expect(request.method, 'POST');

      expect(request.url.path, '/api/v1/ciudadano/register');

      final body = jsonDecode(request.body) as Map;

      expect(body['dni'], '01234567');
      expect(body['first_name'], 'Ciudadano');
      expect(body['last_name'], 'Prueba');
      expect(body['email'], 'ciudadano@example.com');
      expect(body['password'], ' Password123! ');
      expect(body['password_confirmation'], ' Password123! ');
      expect(body.containsKey('zone_id'), false);
      expect(request.headers['authorization'], isNull);

      return jsonResponse(authJson(), 201);
    });

    final result = await repository.register(
      dni: '01234567',
      firstName: ' Ciudadano ',
      lastName: ' Prueba ',
      email: ' CIUDADANO@EXAMPLE.COM ',
      password: ' Password123! ',
      passwordConfirmation: ' Password123! ',
    );

    expect(result.success, true);
    expect(result.accessToken, '1|test-token');
    expect(result.citizen.hasZone, false);
  });

  test('login sends credentials and returns session', () async {
    final repository = createRepository((request) async {
      expect(request.method, 'POST');

      expect(request.url.path, '/api/v1/ciudadano/login');

      final body = jsonDecode(request.body) as Map;

      expect(body['email'], 'ciudadano@example.com');
      expect(body['password'], 'Password123!');
      expect(request.headers['authorization'], isNull);

      return jsonResponse(authJson(zoneId: 3), 200);
    });

    final result = await repository.login(
      email: ' CIUDADANO@EXAMPLE.COM ',
      password: 'Password123!',
    );

    expect(result.accessToken, '1|test-token');
    expect(result.citizen.zoneId, 3);
    expect(result.citizen.hasZone, true);
  });

  test('profile sends bearer token and returns citizen', () async {
    final repository = createRepository((request) async {
      expect(request.method, 'GET');

      expect(request.url.path, '/api/v1/ciudadano/perfil');

      expect(request.headers['authorization'], 'Bearer 1|test-token');

      return jsonResponse({
        'success': true,
        'message': 'Perfil obtenido correctamente.',
        'citizen': citizenJson(zoneId: 3),
      }, 200);
    });

    final citizen = await repository.profile(token: '1|test-token');

    expect(citizen.id, 1);
    expect(citizen.zoneId, 3);
    expect(citizen.fullName, 'Ciudadano Prueba');
  });

  test('logout sends current bearer token', () async {
    final repository = createRepository((request) async {
      expect(request.method, 'POST');

      expect(request.url.path, '/api/v1/ciudadano/logout');

      expect(request.headers['authorization'], 'Bearer 1|test-token');

      return jsonResponse({
        'success': true,
        'message': 'Sesión cerrada correctamente.',
      }, 200);
    });

    await repository.logout(token: '1|test-token');
  });

  test('profile rejects unsuccessful response', () async {
    final repository = createRepository((request) async {
      return jsonResponse({'success': false}, 200);
    });

    await expectLater(
      repository.profile(token: '1|test-token'),
      apiError(ApiErrorType.invalidResponse),
    );
  });

  test('profile rejects invalid citizen data', () async {
    final repository = createRepository((request) async {
      return jsonResponse({'success': true, 'citizen': null}, 200);
    });

    await expectLater(
      repository.profile(token: '1|test-token'),
      apiError(ApiErrorType.invalidResponse),
    );
  });

  test('logout rejects unsuccessful response', () async {
    final repository = createRepository((request) async {
      return jsonResponse({'success': false}, 200);
    });

    await expectLater(
      repository.logout(token: '1|test-token'),
      apiError(ApiErrorType.invalidResponse),
    );
  });

  test('invalid credentials preserve HTTP 401 error', () async {
    final repository = createRepository((request) async {
      return jsonResponse({
        'success': false,
        'message': 'Credenciales incorrectas.',
      }, 401);
    });

    await expectLater(
      repository.login(email: 'ciudadano@example.com', password: 'Incorrecta'),
      apiError(ApiErrorType.unauthorized),
    );
  });

  test('registration preserves validation errors', () async {
    final repository = createRepository((request) async {
      return jsonResponse({
        'success': false,
        'message': 'Revise los datos ingresados.',
        'errors': {
          'dni': ['El DNI ya se encuentra registrado.'],
        },
      }, 422);
    });

    await expectLater(
      repository.register(
        dni: '01234567',
        firstName: 'Ciudadano',
        lastName: 'Prueba',
        email: 'ciudadano@example.com',
        password: 'Password123!',
        passwordConfirmation: 'Password123!',
      ),
      throwsA(
        isA<ApiException>()
            .having((error) => error.type, 'type', ApiErrorType.validation)
            .having((error) => error.errors['dni'], 'dni errors', [
              'El DNI ya se encuentra registrado.',
            ]),
      ),
    );
  });

  test('connection failure is propagated', () async {
    final repository = createRepository((request) async {
      throw http.ClientException('Connection failed');
    });

    await expectLater(
      repository.profile(token: '1|test-token'),
      apiError(ApiErrorType.connection),
    );
  });

  test('login rejects invalid authentication response', () async {
    final repository = createRepository((request) async {
      final data = authJson()..remove('access_token');

      return jsonResponse(data, 200);
    });

    await expectLater(
      repository.login(
        email: 'ciudadano@example.com',
        password: 'Password123!',
      ),
      apiError(ApiErrorType.invalidResponse),
    );
  });
}
