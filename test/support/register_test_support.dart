import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/app/app_dependencies.dart';
import 'package:topicos_ciudadano/core/network/api_exception.dart';
import 'package:topicos_ciudadano/features/auth/data/models/auth_response_model.dart';

import 'test_dependencies.dart';

class RegisterTestRepository extends NoNetworkRepository {
  RegisterTestRepository({this.failure, this.gate});

  ApiException? failure;
  final Future<void>? gate;

  int registerCalls = 0;

  Map<String, String>? receivedData;

  @override
  Future<AuthResponseModel> register({
    required String dni,
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    registerCalls++;

    receivedData = {
      'dni': dni,
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      'password': password,
      'password_confirmation': passwordConfirmation,
    };

    if (gate != null) {
      await gate;
    }

    final error = failure;

    if (error != null) {
      throw error;
    }

    return AuthResponseModel.fromJson({
      'success': true,
      'message': 'Registro correcto.',
      'token_type': 'Bearer',
      'access_token': 'test-register-token',
      'citizen': {
        'id': 10,
        'dni': dni,
        'first_name': firstName,
        'last_name': lastName,
        'full_name': '$firstName $lastName',
        'email': email,
        'zone_id': null,
      },
    });
  }
}

AppDependencies createRegisterTestDependencies() {
  return AppDependencies.injected(
    repository: RegisterTestRepository(),
    storage: TestTokenStorage(),
  );
}

Future<void> fillRegisterForm(
  WidgetTester tester, {
  String confirmation = 'Prueba1234',
}) async {
  final fields = find.byType(TextFormField);

  expect(fields, findsNWidgets(6));

  final values = [
    '00000001',
    'Ciudadano',
    'Prueba',
    'ciudadano@example.com',
    'Prueba1234',
    confirmation,
  ];

  for (var index = 0; index < values.length; index++) {
    final field = fields.at(index);

    await tester.ensureVisible(field);
    await tester.enterText(field, values[index]);
    await tester.pump();
  }
}

Future<void> submitRegisterForm(WidgetTester tester) async {
  final button = find.widgetWithText(FilledButton, 'Crear cuenta');

  await tester.ensureVisible(button);
  await tester.tap(button);
}
