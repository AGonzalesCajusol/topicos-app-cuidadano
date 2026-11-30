import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/main.dart';
import 'package:topicos_ciudadano/app/app_dependencies.dart';
import 'package:topicos_ciudadano/core/network/api_exception.dart';

import 'package:topicos_ciudadano/features/auth/presentation/auth_scope.dart';
import 'package:topicos_ciudadano/features/profile/presentation/profile_page.dart';
import 'package:topicos_ciudadano/features/welcome/presentation/welcome_page.dart';
import 'package:topicos_ciudadano/features/zone/presentation/zone_page.dart';

import '../../support/test_dependencies.dart';

class _LogoutRepository extends LoginTestRepository {
  _LogoutRepository({super.zoneId = 5, this.logoutFailure, this.logoutGate});

  ApiException? logoutFailure;
  final Future<void>? logoutGate;

  int logoutCalls = 0;
  String? receivedToken;

  @override
  Future<void> logout({required String token}) async {
    logoutCalls++;
    receivedToken = token;

    if (logoutGate != null) {
      await logoutGate;
    }

    final error = logoutFailure;

    if (error != null) {
      throw error;
    }
  }
}

Future<void> _tapLabel(WidgetTester tester, String label) async {
  final finder = find.text(label);

  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _signIn(
  WidgetTester tester,
  _LogoutRepository repository,
  TestTokenStorage storage,
) async {
  await tester.pumpWidget(
    TopicosCiudadanoApp(
      createDependencies: () =>
          AppDependencies.injected(repository: repository, storage: storage),
    ),
  );

  await tester.pumpAndSettle();

  await _tapLabel(tester, 'Iniciar sesión');

  await fillLoginForm(tester);
  await submitLoginForm(tester);
  await tester.pumpAndSettle();

  expect(storage.token, 'test-login-token');
}

Future<void> _openProfile(
  WidgetTester tester,
  _LogoutRepository repository,
  TestTokenStorage storage,
) async {
  await _signIn(tester, repository, storage);

  await tester.tap(find.widgetWithText(NavigationDestination, 'Perfil'));

  await tester.pumpAndSettle();

  expect(find.byType(ProfilePage), findsOneWidget);
}

Future<void> _openConfirmation(WidgetTester tester) async {
  await _tapLabel(tester, 'Cerrar sesión');

  expect(find.text('¿Cerrar sesión?'), findsOneWidget);
}

Future<void> _confirmLogout(WidgetTester tester) async {
  await tester.tap(find.text('Sí, cerrar sesión'));
}

void _expectSignedOut(WidgetTester tester, TestTokenStorage storage) {
  expect(storage.token, isNull);
  expect(storage.deletes, 1);

  expect(find.byType(WelcomePage), findsOneWidget);

  expect(find.byType(ProfilePage, skipOffstage: false), findsNothing);

  final context = tester.element(find.byType(WelcomePage));

  expect(AuthScope.read(context).isAuthenticated, isFalse);

  expect(Navigator.of(context).canPop(), isFalse);

  expect(tester.takeException(), isNull);
}

void main() {
  testWidgets('Profile displays authenticated citizen data', (tester) async {
    final repository = _LogoutRepository();
    final storage = TestTokenStorage();

    await _openProfile(tester, repository, storage);

    expect(find.text('Mi perfil'), findsOneWidget);

    expect(find.text('Ciudadano Prueba'), findsNWidgets(2));

    expect(find.text('00000001'), findsOneWidget);

    expect(find.text('ciudadano@example.com'), findsOneWidget);

    expect(find.text('Zona asignada · ID 5'), findsOneWidget);

    expect(find.text('Cerrar sesión (provisional)'), findsNothing);

    expect(repository.logoutCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cancelling logout preserves session', (tester) async {
    final repository = _LogoutRepository();
    final storage = TestTokenStorage();

    await _openProfile(tester, repository, storage);

    await _openConfirmation(tester);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(repository.logoutCalls, 0);
    expect(storage.deletes, 0);
    expect(storage.token, 'test-login-token');

    final auth = AuthScope.read(tester.element(find.byType(ProfilePage)));

    expect(auth.isAuthenticated, isTrue);
  });

  testWidgets('Successful logout clears session and routes', (tester) async {
    final repository = _LogoutRepository();
    final storage = TestTokenStorage();

    await _openProfile(tester, repository, storage);

    await _openConfirmation(tester);
    await _confirmLogout(tester);
    await tester.pumpAndSettle();

    expect(repository.logoutCalls, 1);

    expect(repository.receivedToken, 'test-login-token');

    _expectSignedOut(tester, storage);
  });

  testWidgets('Unauthorized logout clears invalid token', (tester) async {
    final repository = _LogoutRepository(
      logoutFailure: const ApiException(
        type: ApiErrorType.unauthorized,
        statusCode: 401,
        message: 'Token inválido.',
      ),
    );

    final storage = TestTokenStorage();

    await _openProfile(tester, repository, storage);

    await _openConfirmation(tester);
    await _confirmLogout(tester);
    await tester.pumpAndSettle();

    expect(repository.logoutCalls, 1);

    _expectSignedOut(tester, storage);
  });

  testWidgets('Connection failure preserves session and retries', (
    tester,
  ) async {
    final repository = _LogoutRepository(
      logoutFailure: const ApiException(
        type: ApiErrorType.connection,
        message: 'No se pudo conectar con el servidor.',
      ),
    );

    final storage = TestTokenStorage();

    await _openProfile(tester, repository, storage);

    await _openConfirmation(tester);
    await _confirmLogout(tester);
    await tester.pumpAndSettle();

    expect(repository.logoutCalls, 1);
    expect(storage.deletes, 0);
    expect(storage.token, 'test-login-token');

    expect(find.text('No se pudo conectar con el servidor.'), findsOneWidget);

    final auth = AuthScope.read(tester.element(find.byType(ProfilePage)));

    expect(auth.isAuthenticated, isTrue);

    repository.logoutFailure = null;

    await _openConfirmation(tester);
    await _confirmLogout(tester);
    await tester.pumpAndSettle();

    expect(repository.logoutCalls, 2);

    _expectSignedOut(tester, storage);
  });

  testWidgets('Citizen without zone can logout', (tester) async {
    final repository = _LogoutRepository(zoneId: null);

    final storage = TestTokenStorage();

    await _signIn(tester, repository, storage);

    expect(find.byType(ZonePage), findsOneWidget);

    expect(find.byType(NavigationBar), findsNothing);

    await _openConfirmation(tester);
    await _confirmLogout(tester);
    await tester.pumpAndSettle();

    expect(repository.logoutCalls, 1);

    _expectSignedOut(tester, storage);

    expect(find.byType(ZonePage, skipOffstage: false), findsNothing);
  });

  testWidgets('Pending logout disables the logout button', (tester) async {
    final gate = Completer<void>();

    final repository = _LogoutRepository(logoutGate: gate.future);

    final storage = TestTokenStorage();

    await _openProfile(tester, repository, storage);

    await _openConfirmation(tester);
    await _confirmLogout(tester);

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(repository.logoutCalls, 1);
    expect(storage.deletes, 0);

    final button = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Cerrando sesión'),
    );

    expect(button.onPressed, isNull);

    gate.complete();

    await tester.pumpAndSettle();

    expect(repository.logoutCalls, 1);

    _expectSignedOut(tester, storage);
  });
}
