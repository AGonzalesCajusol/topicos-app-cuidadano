import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:topicos_ciudadano/main.dart';
import 'package:topicos_ciudadano/app/app_dependencies.dart';
import 'package:topicos_ciudadano/core/network/api_client.dart';
import 'package:topicos_ciudadano/features/auth/application/auth_controller.dart';
import 'package:topicos_ciudadano/features/auth/data/repositories/auth_repository.dart';
import 'package:topicos_ciudadano/features/profile/presentation/profile_page.dart';
import 'package:topicos_ciudadano/features/welcome/presentation/welcome_page.dart';

import '../../support/test_dependencies.dart';

const _basePath = '/api/v1/ciudadano';

Map<String, dynamic> _citizen({int? zoneId}) {
  return {
    'id': 1,
    'dni': '00000001',
    'first_name': 'Ciudadano',
    'last_name': 'Prueba',
    'full_name': 'Ciudadano Prueba',
    'email': 'ciudadano@example.com',
    'zone_id': zoneId,
  };
}

Map<String, dynamic> _authResponse({required String token, int? zoneId}) {
  return {
    'success': true,
    'message': 'Operación correcta.',
    'token_type': 'Bearer',
    'access_token': token,
    'citizen': _citizen(zoneId: zoneId),
  };
}

Map<String, dynamic> _profileResponse({int? zoneId}) {
  return {
    'success': true,
    'message': 'Perfil recuperado.',
    'citizen': _citizen(zoneId: zoneId),
  };
}

const _registrationBody = <String, dynamic>{
  'dni': '00000001',
  'first_name': 'Ciudadano',
  'last_name': 'Prueba',
  'email': 'ciudadano@example.com',
  'password': 'Prueba1234',
  'password_confirmation': 'Prueba1234',
};

const _loginBody = <String, dynamic>{
  'email': 'ciudadano@example.com',
  'password': 'Prueba1234',
};

class _Exchange {
  const _Exchange({
    required this.method,
    required this.endpoint,
    this.token,
    this.body,
    this.statusCode = 200,
    this.response = const {},
    this.connectionFailure = false,
  });

  final String method;
  final String endpoint;
  final String? token;
  final Map<String, dynamic>? body;
  final int statusCode;
  final Map<String, dynamic> response;
  final bool connectionFailure;
}

class _HttpScenario {
  _HttpScenario(this.exchanges, {String? savedToken})
    : storage = TestTokenStorage(token: savedToken) {
    client = ApiClient(
      baseUri: Uri.parse('https://ciudadano.test$_basePath'),
      client: MockClient(_handleRequest),
    );

    repository = LaravelAuthRepository(apiClient: client);

    addTearDown(client.close);
  }

  final List<_Exchange> exchanges;
  final TestTokenStorage storage;

  late final ApiClient client;
  late final LaravelAuthRepository repository;

  int requests = 0;

  Future<http.Response> _handleRequest(http.Request request) async {
    expect(
      requests,
      lessThan(exchanges.length),
      reason: 'Solicitud HTTP inesperada.',
    );

    final exchange = exchanges[requests];

    requests++;

    expect(request.method, exchange.method);

    expect(request.url.path, '$_basePath/${exchange.endpoint}');

    expect(request.url.host, 'ciudadano.test');

    final headers = {
      for (final entry in request.headers.entries)
        entry.key.toLowerCase(): entry.value,
    };

    expect(headers['accept'], contains('application/json'));

    expect(
      headers['authorization'],
      exchange.token == null ? isNull : 'Bearer ${exchange.token}',
    );

    if (exchange.body != null) {
      expect(headers['content-type'], contains('application/json'));

      expect(jsonDecode(request.body), exchange.body);
    }

    if (exchange.connectionFailure) {
      throw http.ClientException('Simulated connection failure', request.url);
    }

    return http.Response(
      jsonEncode(exchange.response),
      exchange.statusCode,
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );
  }

  AppDependencies createDependencies() {
    return AppDependencies.injected(repository: repository, storage: storage);
  }

  AppDependencies createTestSession() {
    final dependencies = createDependencies();

    addTearDown(dependencies.dispose);

    return dependencies;
  }

  void verifyCompleted() {
    expect(
      requests,
      exchanges.length,
      reason: 'No se ejecutaron todas las solicitudes esperadas.',
    );
  }
}

Future<void> _register(AuthController auth) {
  return auth.register(
    dni: '00000001',
    firstName: 'Ciudadano',
    lastName: 'Prueba',
    email: 'ciudadano@example.com',
    password: 'Prueba1234',
    passwordConfirmation: 'Prueba1234',
  );
}

Future<void> _login(AuthController auth) {
  return auth.login(email: 'ciudadano@example.com', password: 'Prueba1234');
}

Future<void> _tapLabel(WidgetTester tester, String label) async {
  final finder = find.text(label);

  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  test('Registration restoration logout and login use HTTP contract', () async {
    final scenario = _HttpScenario([
      _Exchange(
        method: 'POST',
        endpoint: 'register',
        body: _registrationBody,
        statusCode: 201,
        response: _authResponse(token: 'registration-token'),
      ),
      _Exchange(
        method: 'GET',
        endpoint: 'perfil',
        token: 'registration-token',
        response: _profileResponse(),
      ),
      const _Exchange(
        method: 'POST',
        endpoint: 'logout',
        token: 'registration-token',
        response: {'success': true, 'message': 'Sesión cerrada.'},
      ),
      _Exchange(
        method: 'POST',
        endpoint: 'login',
        body: _loginBody,
        response: _authResponse(token: 'new-login-token', zoneId: 5),
      ),
    ]);

    final firstSession = scenario.createTestSession();

    await firstSession.auth.restoreSession();

    expect(scenario.requests, 0);

    await _register(firstSession.auth);

    expect(firstSession.auth.isAuthenticated, isTrue);

    expect(firstSession.auth.needsZone, isTrue);

    expect(scenario.storage.token, 'registration-token');

    firstSession.dispose();

    // Simula una nueva instancia de la aplicación.
    final secondSession = scenario.createTestSession();

    final auth = secondSession.auth;

    await auth.restoreSession();

    expect(auth.isAuthenticated, isTrue);
    expect(auth.needsZone, isTrue);
    expect(auth.citizen!.dni, '00000001');

    await auth.logout();

    expect(auth.isAuthenticated, isFalse);
    expect(scenario.storage.token, isNull);
    expect(scenario.storage.deletes, 1);

    await _login(auth);

    expect(auth.isAuthenticated, isTrue);
    expect(auth.needsZone, isFalse);
    expect(auth.citizen!.zoneId, 5);

    expect(scenario.storage.token, 'new-login-token');

    expect(scenario.storage.writes, 2);

    scenario.verifyCompleted();
  });

  test('HTTP login normalizes email but preserves password', () async {
    const password = ' Prueba1234 ';

    final scenario = _HttpScenario([
      _Exchange(
        method: 'POST',
        endpoint: 'login',
        body: const {'email': 'ciudadano@example.com', 'password': password},
        response: _authResponse(token: 'normalized-login-token', zoneId: 5),
      ),
    ]);

    final auth = scenario.createTestSession().auth;

    await auth.restoreSession();

    await auth.login(email: ' CIUDADANO@EXAMPLE.COM ', password: password);

    expect(auth.isAuthenticated, isTrue);

    expect(scenario.storage.token, 'normalized-login-token');

    scenario.verifyCompleted();
  });

  test('HTTP registration 422 preserves field errors', () async {
    final scenario = _HttpScenario([
      const _Exchange(
        method: 'POST',
        endpoint: 'register',
        body: _registrationBody,
        statusCode: 422,
        response: {
          'success': false,
          'message': 'Revisa los datos ingresados.',
          'errors': {
            'dni': ['El DNI ya está registrado.'],
            'email': ['El correo ya está registrado.'],
          },
        },
      ),
    ]);

    final auth = scenario.createTestSession().auth;

    await auth.restoreSession();

    await _register(auth);

    expect(auth.isAuthenticated, isFalse);
    expect(auth.status, AuthStatus.unauthenticated);

    expect(auth.validationErrors['dni'], ['El DNI ya está registrado.']);

    expect(auth.validationErrors['email'], ['El correo ya está registrado.']);

    expect(scenario.storage.token, isNull);
    expect(scenario.storage.writes, 0);

    scenario.verifyCompleted();
  });

  test('HTTP login 401 does not create a local session', () async {
    final scenario = _HttpScenario([
      const _Exchange(
        method: 'POST',
        endpoint: 'login',
        body: _loginBody,
        statusCode: 401,
        response: {
          'success': false,
          'message': 'Correo electrónico o contraseña incorrectos.',
        },
      ),
    ]);

    final auth = scenario.createTestSession().auth;

    await auth.restoreSession();

    await _login(auth);

    expect(auth.isAuthenticated, isFalse);
    expect(auth.citizen, isNull);

    expect(auth.errorMessage, 'Correo electrónico o contraseña incorrectos.');

    expect(scenario.storage.token, isNull);
    expect(scenario.storage.writes, 0);

    scenario.verifyCompleted();
  });

  test(
    'HTTP restoration preserves token offline and removes invalid token',
    () async {
      final scenario = _HttpScenario([
        const _Exchange(
          method: 'GET',
          endpoint: 'perfil',
          token: 'saved-token',
          connectionFailure: true,
        ),
        const _Exchange(
          method: 'GET',
          endpoint: 'perfil',
          token: 'saved-token',
          statusCode: 401,
          response: {'message': 'Unauthenticated.'},
        ),
      ], savedToken: 'saved-token');

      final auth = scenario.createTestSession().auth;

      await auth.restoreSession();

      expect(auth.status, AuthStatus.error);
      expect(auth.isAuthenticated, isFalse);

      expect(scenario.storage.token, 'saved-token');

      expect(scenario.storage.deletes, 0);

      // Reintentar cuando vuelve la conexión.
      await auth.restoreSession();

      expect(auth.status, AuthStatus.unauthenticated);

      expect(auth.isAuthenticated, isFalse);
      expect(scenario.storage.token, isNull);
      expect(scenario.storage.deletes, 1);

      scenario.verifyCompleted();
    },
  );

  testWidgets('Login profile and logout integrate UI with HTTP client', (
    tester,
  ) async {
    final scenario = _HttpScenario([
      _Exchange(
        method: 'POST',
        endpoint: 'login',
        body: _loginBody,
        response: _authResponse(token: 'ui-session-token', zoneId: 5),
      ),
      const _Exchange(
        method: 'POST',
        endpoint: 'logout',
        token: 'ui-session-token',
        response: {'success': true, 'message': 'Sesión cerrada.'},
      ),
    ]);

    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: scenario.createDependencies),
    );

    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsOneWidget);

    await _tapLabel(tester, 'Iniciar sesión');

    await fillLoginForm(tester);
    await submitLoginForm(tester);

    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);

    expect(scenario.storage.token, 'ui-session-token');

    await tester.tap(find.widgetWithText(NavigationDestination, 'Perfil'));

    await tester.pumpAndSettle();

    expect(find.byType(ProfilePage), findsOneWidget);

    expect(find.text('ciudadano@example.com'), findsOneWidget);

    expect(find.text('Zona asignada · ID 5'), findsOneWidget);

    await _tapLabel(tester, 'Cerrar sesión');

    await tester.tap(find.text('Sí, cerrar sesión'));

    await tester.pumpAndSettle();

    expect(scenario.storage.token, isNull);
    expect(scenario.storage.deletes, 1);

    expect(find.byType(WelcomePage), findsOneWidget);

    expect(find.byType(ProfilePage, skipOffstage: false), findsNothing);

    final context = tester.element(find.byType(WelcomePage));

    expect(Navigator.of(context).canPop(), isFalse);

    expect(tester.takeException(), isNull);

    scenario.verifyCompleted();

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
