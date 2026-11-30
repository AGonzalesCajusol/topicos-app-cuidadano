import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/main.dart';
import 'package:topicos_ciudadano/app/app_dependencies.dart';
import 'package:topicos_ciudadano/core/navigation/app_router.dart';
import 'package:topicos_ciudadano/core/network/api_exception.dart';
import 'package:topicos_ciudadano/features/auth/presentation/auth_scope.dart';
import 'package:topicos_ciudadano/features/auth/presentation/login_page.dart';
import 'package:topicos_ciudadano/features/zone/presentation/zone_page.dart';
import 'package:topicos_ciudadano/features/welcome/presentation/welcome_page.dart';
import 'package:topicos_ciudadano/shared/widgets/app_button.dart';

import '../../support/test_dependencies.dart';

Future<void> _openLogin(
  WidgetTester tester,
  LoginTestRepository repository,
  TestTokenStorage storage,
) async {
  await tester.pumpWidget(
    TopicosCiudadanoApp(
      createDependencies: () =>
          AppDependencies.injected(repository: repository, storage: storage),
    ),
  );

  await tester.pumpAndSettle();

  final button = find.text('Iniciar sesión');

  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();

  expect(find.byType(LoginPage), findsOneWidget);
}

void main() {
  testWidgets('Invalid login form does not call repository', (tester) async {
    final repository = LoginTestRepository();
    final storage = TestTokenStorage();

    await _openLogin(tester, repository, storage);

    await submitLoginForm(tester);
    await tester.pumpAndSettle();

    expect(repository.loginCalls, 0);
    expect(storage.writes, 0);

    expect(find.text('Ingresa tu correo electrónico.'), findsOneWidget);

    expect(find.text('Ingresa tu contraseña.'), findsOneWidget);
  });

  testWidgets('Rejected login shows server error', (tester) async {
    final repository = LoginTestRepository(
      failure: const ApiException(
        type: ApiErrorType.unauthorized,
        statusCode: 401,
        message: 'Correo electrónico o contraseña incorrectos.',
      ),
    );

    final storage = TestTokenStorage();

    await _openLogin(tester, repository, storage);

    await fillLoginForm(tester);
    await submitLoginForm(tester);
    await tester.pumpAndSettle();

    expect(repository.loginCalls, 1);
    expect(storage.writes, 0);

    expect(
      find.text('Correo electrónico o contraseña incorrectos.'),
      findsOneWidget,
    );

    expect(find.byType(LoginPage), findsOneWidget);
  });

  testWidgets('Server validation appears in login fields', (tester) async {
    final repository = LoginTestRepository(
      failure: const ApiException(
        type: ApiErrorType.validation,
        statusCode: 422,
        message: 'Revisa los datos ingresados.',
        errors: {
          'email': ['El correo no es válido.'],
        },
      ),
    );

    final storage = TestTokenStorage();

    await _openLogin(tester, repository, storage);

    await fillLoginForm(tester);
    await submitLoginForm(tester);
    await tester.pumpAndSettle();

    expect(find.text('El correo no es válido.'), findsOneWidget);

    expect(storage.writes, 0);

    await tester.enterText(
      find.byType(TextFormField).first,
      'otro@example.com',
    );

    await tester.pumpAndSettle();

    expect(find.text('El correo no es válido.'), findsNothing);
  });

  testWidgets('Successful login without zone opens zone', (tester) async {
    final repository = LoginTestRepository(zoneId: null);

    final storage = TestTokenStorage();

    await _openLogin(tester, repository, storage);

    await fillLoginForm(tester);
    await submitLoginForm(tester);
    await tester.pumpAndSettle();

    expect(repository.loginCalls, 1);

    expect(repository.receivedEmail, 'ciudadano@example.com');

    expect(repository.receivedPassword, 'Prueba1234');

    expect(storage.token, 'test-login-token');
    expect(storage.writes, 1);

    expect(find.byType(ZonePage), findsOneWidget);

    expect(find.byType(LoginPage, skipOffstage: false), findsNothing);

    expect(find.byType(WelcomePage, skipOffstage: false), findsNothing);

    final context = tester.element(find.byType(ZonePage));

    expect(Navigator.of(context).canPop(), isFalse);

    expect(AuthScope.read(context).needsZone, isTrue);
  });

  testWidgets('Successful login with zone opens main', (tester) async {
    final repository = LoginTestRepository(zoneId: 5);

    final storage = TestTokenStorage();

    await _openLogin(tester, repository, storage);

    await fillLoginForm(tester);
    await submitLoginForm(tester);
    await tester.pumpAndSettle();

    expect(storage.writes, 1);

    expect(find.byType(MainNavigationPage), findsOneWidget);

    expect(find.byType(LoginPage, skipOffstage: false), findsNothing);

    final context = tester.element(find.byType(MainNavigationPage));

    final auth = AuthScope.read(context);

    expect(auth.isAuthenticated, isTrue);
    expect(auth.citizen!.zoneId, 5);
  });

  testWidgets('Pending login disables duplicate submission', (tester) async {
    final gate = Completer<void>();

    final repository = LoginTestRepository(gate: gate.future);

    final storage = TestTokenStorage();

    await _openLogin(tester, repository, storage);

    await fillLoginForm(tester);
    await submitLoginForm(tester);

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(repository.loginCalls, 1);

    final button = tester.widget<AppButton>(find.byType(AppButton));

    expect(button.isLoading, isTrue);

    final filledButton = tester.widget<FilledButton>(find.byType(FilledButton));

    expect(filledButton.onPressed, isNull);

    for (final field in tester.widgetList<TextFormField>(
      find.byType(TextFormField),
    )) {
      expect(field.enabled, isFalse);
    }

    expect(storage.writes, 0);

    gate.complete();

    await tester.pumpAndSettle();

    expect(repository.loginCalls, 1);
    expect(storage.writes, 1);

    expect(find.byType(MainNavigationPage), findsOneWidget);
  });

  testWidgets('Connection error allows login retry', (tester) async {
    final repository = LoginTestRepository(
      failure: const ApiException(
        type: ApiErrorType.connection,
        message: 'No se pudo conectar con el servidor.',
      ),
    );

    final storage = TestTokenStorage();

    await _openLogin(tester, repository, storage);

    await fillLoginForm(tester);
    await submitLoginForm(tester);
    await tester.pumpAndSettle();

    expect(find.text('No se pudo conectar con el servidor.'), findsOneWidget);

    expect(storage.writes, 0);

    repository.failure = null;

    await submitLoginForm(tester);
    await tester.pumpAndSettle();

    expect(repository.loginCalls, 2);
    expect(storage.writes, 1);

    expect(find.byType(MainNavigationPage), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
