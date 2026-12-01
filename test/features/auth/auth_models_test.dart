import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/core/network/api_exception.dart';
import 'package:topicos_ciudadano/features/auth/data/models/citizen_model.dart';
import 'package:topicos_ciudadano/features/auth/data/models/auth_response_model.dart';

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

Map<String, dynamic> authJson() {
  return {
    'success': true,
    'message': 'Inicio de sesión exitoso.',
    'token_type': 'Bearer',
    'access_token': '1|test-token',
    'citizen': citizenJson(),
  };
}

void main() {
  final invalidResponse = throwsA(
    isA<ApiException>().having(
      (error) => error.type,
      'type',
      ApiErrorType.invalidResponse,
    ),
  );

  group('CitizenModel', () {
    test('parses citizen without zone', () {
      final citizen = CitizenModel.fromJson(citizenJson());

      expect(citizen.id, 1);
      expect(citizen.dni, '01234567');
      expect(citizen.firstName, 'Ciudadano');
      expect(citizen.lastName, 'Prueba');
      expect(citizen.fullName, 'Ciudadano Prueba');
      expect(citizen.email, 'ciudadano@example.com');
      expect(citizen.zoneId, isNull);
      expect(citizen.hasZone, false);
    });

    test('parses citizen with assigned zone', () {
      final citizen = CitizenModel.fromJson(citizenJson(zoneId: 3));

      expect(citizen.zoneId, 3);
      expect(citizen.hasZone, true);
    });

    test('rejects missing zone field', () {
      final json = citizenJson()..remove('zone_id');

      expect(() => CitizenModel.fromJson(json), invalidResponse);
    });

    test('rejects invalid citizen ID', () {
      final json = citizenJson()..['id'] = 0;

      expect(() => CitizenModel.fromJson(json), invalidResponse);
    });

    test('rejects invalid zone ID', () {
      final json = citizenJson()..['zone_id'] = -1;

      expect(() => CitizenModel.fromJson(json), invalidResponse);
    });

    test('rejects invalid DNI', () {
      final json = citizenJson()..['dni'] = '123ABC';

      expect(() => CitizenModel.fromJson(json), invalidResponse);
    });

    test('rejects missing email', () {
      final json = citizenJson()..remove('email');

      expect(() => CitizenModel.fromJson(json), invalidResponse);
    });

    test('rejects invalid citizen object', () {
      expect(() => CitizenModel.fromJson([]), invalidResponse);
    });
  });

  group('AuthResponseModel', () {
    test('parses successful authentication response', () {
      final response = AuthResponseModel.fromJson(authJson());

      expect(response.success, true);
      expect(response.message, 'Inicio de sesión exitoso.');
      expect(response.tokenType, 'Bearer');
      expect(response.accessToken, '1|test-token');
      expect(response.citizen.id, 1);
      expect(response.citizen.hasZone, false);
    });

    test('rejects unsuccessful response', () {
      final json = authJson()..['success'] = false;

      expect(() => AuthResponseModel.fromJson(json), invalidResponse);
    });

    test('rejects empty token', () {
      final json = authJson()..['access_token'] = '';

      expect(() => AuthResponseModel.fromJson(json), invalidResponse);
    });

    test('rejects unsupported token type', () {
      final json = authJson()..['token_type'] = 'Basic';

      expect(() => AuthResponseModel.fromJson(json), invalidResponse);
    });

    test('rejects invalid citizen data', () {
      final json = authJson()..['citizen'] = null;

      expect(() => AuthResponseModel.fromJson(json), invalidResponse);
    });

    test('rejects missing authentication message', () {
      final json = authJson()..remove('message');

      expect(() => AuthResponseModel.fromJson(json), invalidResponse);
    });
  });
}
