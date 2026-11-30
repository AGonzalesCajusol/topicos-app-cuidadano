import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/features/auth/presentation/validators/auth_validators.dart';

void main() {
  group('AuthValidators', () {
    test('accepts valid DNI with leading zero', () {
      expect(AuthValidators.dni('01234567'), isNull);
    });

    test('rejects empty or invalid DNI', () {
      for (final value in ['', '1234567', '123456789', '1234ABCD']) {
        expect(AuthValidators.dni(value), isNotNull);
      }
    });

    test('accepts valid names', () {
      expect(AuthValidators.firstName('José Luis'), isNull);

      expect(AuthValidators.lastName('González Pérez'), isNull);
    });

    test('rejects empty or excessively long names', () {
      expect(AuthValidators.firstName(''), isNotNull);

      expect(AuthValidators.lastName('   '), isNotNull);

      expect(AuthValidators.firstName('a' * 101), isNotNull);
    });

    test('accepts valid email', () {
      expect(AuthValidators.email(' ciudadano@example.com '), isNull);
    });

    test('rejects invalid email', () {
      for (final value in [
        '',
        'correo',
        'correo@',
        'correo@dominio',
        'correo @dominio.com',
      ]) {
        expect(AuthValidators.email(value), isNotNull);
      }
    });

    test('login password is required', () {
      expect(AuthValidators.loginPassword(''), isNotNull);

      expect(AuthValidators.loginPassword('abc'), isNull);
    });

    test('register password requires eight characters', () {
      expect(AuthValidators.registerPassword('1234567'), isNotNull);

      expect(AuthValidators.registerPassword('12345678'), isNull);
    });

    test('password byte limit and null character are checked', () {
      expect(AuthValidators.registerPassword('a' * 72), isNull);

      expect(AuthValidators.registerPassword('a' * 73), isNotNull);

      expect(AuthValidators.registerPassword('á' * 37), isNotNull);

      expect(AuthValidators.loginPassword('Password\u0000'), isNotNull);
    });

    test('password confirmation must match exactly', () {
      expect(
        AuthValidators.passwordConfirmation('Password123!', 'Password123!'),
        isNull,
      );

      expect(
        AuthValidators.passwordConfirmation('Password123! ', 'Password123!'),
        isNotNull,
      );

      expect(
        AuthValidators.passwordConfirmation('', 'Password123!'),
        isNotNull,
      );
    });
  });
}
