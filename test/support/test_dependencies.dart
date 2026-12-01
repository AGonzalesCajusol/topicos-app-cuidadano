import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/app/app_dependencies.dart';
import 'package:topicos_ciudadano/core/storage/secure_storage_service.dart';
import 'package:topicos_ciudadano/core/network/api_exception.dart';
import 'package:topicos_ciudadano/features/auth/data/models/auth_response_model.dart';
import 'package:topicos_ciudadano/features/auth/data/repositories/auth_repository.dart';
import 'package:topicos_ciudadano/features/auth/presentation/auth_scope.dart';

class TestTokenStorage implements TokenStorage {
  TestTokenStorage({this.token});

  String? token;

  int reads = 0;
  int writes = 0;
  int deletes = 0;

  @override
  Future<String?> readToken() async {
    reads++;
    return token;
  }

  @override
  Future<void> saveToken(String token) async {
    writes++;
    this.token = token;
  }

  @override
  Future<void> deleteToken() async {
    deletes++;
    token = null;
  }
}

class NoNetworkRepository implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw StateError('Solicitud inesperada al repositorio de pruebas.');
  }
}

AppDependencies createTestDependencies() {
  return AppDependencies.injected(
    repository: NoNetworkRepository(),
    storage: TestTokenStorage(),
  );
}

class LoginTestRepository extends NoNetworkRepository {
  LoginTestRepository({this.zoneId = 5, this.failure, this.gate});

  final int? zoneId;
  ApiException? failure;
  final Future<void>? gate;

  int loginCalls = 0;

  String? receivedEmail;
  String? receivedPassword;

  @override
  Future<AuthResponseModel> login({
    required String email,
    required String password,
  }) async {
    loginCalls++;

    receivedEmail = email;
    receivedPassword = password;

    if (gate != null) {
      await gate;
    }

    final error = failure;

    if (error != null) {
      throw error;
    }

    return AuthResponseModel.fromJson({
      'success': true,
      'message': 'Inicio de sesión correcto.',
      'token_type': 'Bearer',
      'access_token': 'test-login-token',
      'citizen': {
        'id': 1,
        'dni': '00000001',
        'first_name': 'Ciudadano',
        'last_name': 'Prueba',
        'full_name': 'Ciudadano Prueba',
        'email': 'ciudadano@example.com',
        'zone_id': zoneId,
      },
    });
  }
}

AppDependencies createLoginTestDependencies() {
  return AppDependencies.injected(
    repository: LoginTestRepository(),
    storage: TestTokenStorage(),
  );
}

class TestAuthHost extends StatefulWidget {
  const TestAuthHost({super.key, required this.child});

  final Widget child;

  @override
  State<TestAuthHost> createState() => _TestAuthHostState();
}

class _TestAuthHostState extends State<TestAuthHost> {
  late final AppDependencies _dependencies;

  @override
  void initState() {
    super.initState();

    _dependencies = createTestDependencies();

    unawaited(_dependencies.auth.restoreSession());
  }

  @override
  void dispose() {
    _dependencies.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AuthScope(controller: _dependencies.auth, child: widget.child);
  }
}

Future<void> fillLoginForm(
  WidgetTester tester, {
  String email = 'ciudadano@example.com',
  String password = 'Prueba1234',
}) async {
  final fields = find.byType(TextFormField);

  expect(fields, findsNWidgets(2));

  await tester.ensureVisible(fields.at(0));
  await tester.enterText(fields.at(0), email);

  await tester.ensureVisible(fields.at(1));
  await tester.enterText(fields.at(1), password);
}

Future<void> submitLoginForm(WidgetTester tester) async {
  final button = find.widgetWithText(FilledButton, 'Iniciar sesión');

  await tester.ensureVisible(button);
  await tester.tap(button);
}
