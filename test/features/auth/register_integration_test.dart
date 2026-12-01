import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/main.dart';
import 'package:topicos_ciudadano/app/app_dependencies.dart';
import 'package:topicos_ciudadano/core/network/api_exception.dart';
import 'package:topicos_ciudadano/features/auth/presentation/auth_scope.dart';
import 'package:topicos_ciudadano/features/auth/presentation/register_page.dart';
import 'package:topicos_ciudadano/features/zone/presentation/zone_page.dart';
import 'package:topicos_ciudadano/features/welcome/presentation/welcome_page.dart';
import 'package:topicos_ciudadano/shared/widgets/app_button.dart';

import '../../support/test_dependencies.dart';
import '../../support/register_test_support.dart';

Future<void> _openRegister(
  WidgetTester tester,
  RegisterTestRepository repository,
  TestTokenStorage storage,
) async {
  await tester.pumpWidget(
    TopicosCiudadanoApp(
      createDependencies: () =>
          AppDependencies.injected(repository: repository, storage: storage),
    ),
  );

  await tester.pumpAndSettle();

  final button = find.text('Crear cuenta');

  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();

  expect(find.byType(RegisterPage), findsOneWidget);
}

void main() {
  testWidgets('Invalid registration does not call repository', (tester) async {
    final repository = RegisterTestRepository();
    final storage = TestTokenStorage();

    await _openRegister(tester, repository, storage);

    await submitRegisterForm(tester);
    await tester.pumpAndSettle();

    expect(repository.registerCalls, 0);
    expect(storage.writes, 0);
    expect(find.byType(RegisterPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Different passwords prevent registration', (tester) async {
    final repository = RegisterTestRepository();
    final storage = TestTokenStorage();

    await _openRegister(tester, repository, storage);

    await fillRegisterForm(tester, confirmation: 'Diferente123');

    await submitRegisterForm(tester);
    await tester.pumpAndSettle();

    expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);

    expect(repository.registerCalls, 0);
    expect(storage.writes, 0);
  });

  testWidgets('Duplicate DNI and email show server errors', (tester) async {
    final repository = RegisterTestRepository(
      failure: const ApiException(
        type: ApiErrorType.validation,
        statusCode: 422,
        message: 'Revisa los datos ingresados.',
        errors: {
          'dni': ['El DNI ya está registrado.'],
          'email': ['El correo ya está registrado.'],
        },
      ),
    );

    final storage = TestTokenStorage();

    await _openRegister(tester, repository, storage);

    await fillRegisterForm(tester);
    await submitRegisterForm(tester);
    await tester.pumpAndSettle();

    expect(repository.registerCalls, 1);
    expect(storage.writes, 0);

    expect(find.text('El DNI ya está registrado.'), findsOneWidget);

    expect(find.text('El correo ya está registrado.'), findsOneWidget);

    final dniField = find.byType(TextFormField).first;

    await tester.ensureVisible(dniField);

    await tester.enterText(dniField, '00000002');

    await tester.pumpAndSettle();

    expect(find.text('El DNI ya está registrado.'), findsNothing);

    expect(find.byType(RegisterPage), findsOneWidget);
  });

  testWidgets('Successful registration saves token and opens zone', (
    tester,
  ) async {
    final repository = RegisterTestRepository();
    final storage = TestTokenStorage();

    await _openRegister(tester, repository, storage);

    await fillRegisterForm(tester);
    await submitRegisterForm(tester);
    await tester.pumpAndSettle();

    expect(repository.registerCalls, 1);

    expect(repository.receivedData, {
      'dni': '00000001',
      'first_name': 'Ciudadano',
      'last_name': 'Prueba',
      'email': 'ciudadano@example.com',
      'password': 'Prueba1234',
      'password_confirmation': 'Prueba1234',
    });

    expect(storage.token, 'test-register-token');
    expect(storage.writes, 1);

    expect(find.byType(ZonePage), findsOneWidget);

    expect(find.byType(RegisterPage, skipOffstage: false), findsNothing);

    expect(find.byType(WelcomePage, skipOffstage: false), findsNothing);

    final context = tester.element(find.byType(ZonePage));

    final auth = AuthScope.read(context);

    expect(auth.isAuthenticated, isTrue);
    expect(auth.needsZone, isTrue);
    expect(auth.citizen!.zoneId, isNull);

    expect(Navigator.of(context).canPop(), isFalse);

    expect(tester.takeException(), isNull);
  });

  testWidgets('Pending registration disables submission', (tester) async {
    final gate = Completer<void>();

    final repository = RegisterTestRepository(gate: gate.future);

    final storage = TestTokenStorage();

    await _openRegister(tester, repository, storage);

    await fillRegisterForm(tester);
    await submitRegisterForm(tester);

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(repository.registerCalls, 1);
    expect(storage.writes, 0);

    final button = tester.widget<AppButton>(find.byType(AppButton));

    expect(button.isLoading, isTrue);

    final filledButton = tester.widget<FilledButton>(find.byType(FilledButton));

    expect(filledButton.onPressed, isNull);

    for (final field in tester.widgetList<TextFormField>(
      find.byType(TextFormField),
    )) {
      expect(field.enabled, isFalse);
    }

    gate.complete();

    await tester.pumpAndSettle();

    expect(repository.registerCalls, 1);
    expect(storage.writes, 1);
    expect(find.byType(ZonePage), findsOneWidget);
  });

  testWidgets('Connection failure preserves registration data', (tester) async {
    final repository = RegisterTestRepository(
      failure: const ApiException(
        type: ApiErrorType.connection,
        message: 'No se pudo conectar con el servidor.',
      ),
    );

    final storage = TestTokenStorage();

    await _openRegister(tester, repository, storage);

    await fillRegisterForm(tester);
    await submitRegisterForm(tester);
    await tester.pumpAndSettle();

    expect(find.text('No se pudo conectar con el servidor.'), findsOneWidget);

    expect(repository.registerCalls, 1);
    expect(storage.writes, 0);

    repository.failure = null;

    // Reintentar sin volver a completar los campos.
    await submitRegisterForm(tester);
    await tester.pumpAndSettle();

    expect(repository.registerCalls, 2);
    expect(storage.writes, 1);

    expect(find.byType(ZonePage), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
