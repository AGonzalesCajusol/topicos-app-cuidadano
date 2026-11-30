import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/main.dart';
import 'package:topicos_ciudadano/app/app_dependencies.dart';
import 'package:topicos_ciudadano/core/navigation/app_routes.dart';
import 'package:topicos_ciudadano/core/navigation/auth_navigation.dart';
import 'package:topicos_ciudadano/features/auth/application/auth_controller.dart';
import 'package:topicos_ciudadano/features/auth/presentation/auth_scope.dart';
import 'package:topicos_ciudadano/features/zone/presentation/zone_page.dart';

import '../support/test_dependencies.dart';
import '../support/register_test_support.dart';

void main() {
  test('Initial status does not choose destination', () {
    final dependencies = createTestDependencies();

    addTearDown(dependencies.dispose);

    expect(AuthNavigation.destinationFor(dependencies.auth), isNull);
  });

  test('Unauthenticated citizen goes to welcome', () async {
    final dependencies = createTestDependencies();

    addTearDown(dependencies.dispose);

    await dependencies.auth.restoreSession();

    expect(AuthNavigation.destinationFor(dependencies.auth), AppRoutes.welcome);
  });

  for (final zoneId in <int?>[null, 5]) {
    test('Authenticated destination with zone $zoneId', () async {
      final dependencies = AppDependencies.injected(
        repository: LoginTestRepository(zoneId: zoneId),
        storage: TestTokenStorage(),
      );

      addTearDown(dependencies.dispose);

      final auth = dependencies.auth;

      await auth.restoreSession();

      await auth.login(email: 'ciudadano@example.com', password: 'Prueba1234');

      expect(auth.isAuthenticated, isTrue);

      expect(
        AuthNavigation.destinationFor(auth),
        zoneId == null ? AppRoutes.zone : AppRoutes.main,
      );
    });
  }

  test('Restoration error returns recovery route', () async {
    final storage = TestTokenStorage(token: 'saved-test-token');

    final dependencies = AppDependencies.injected(
      repository: NoNetworkRepository(),
      storage: storage,
    );

    addTearDown(dependencies.dispose);

    await dependencies.auth.restoreSession();

    expect(dependencies.auth.status, AuthStatus.error);

    expect(AuthNavigation.destinationFor(dependencies.auth), AppRoutes.welcome);

    expect(storage.token, 'saved-test-token');
    expect(storage.deletes, 0);
  });

  test('Busy authentication does not navigate', () async {
    final gate = Completer<void>();

    final dependencies = AppDependencies.injected(
      repository: LoginTestRepository(gate: gate.future),
      storage: TestTokenStorage(),
    );

    addTearDown(dependencies.dispose);

    final auth = dependencies.auth;

    await auth.restoreSession();

    final operation = auth.login(
      email: 'ciudadano@example.com',
      password: 'Prueba1234',
    );

    expect(auth.isBusy, isTrue);

    expect(AuthNavigation.destinationFor(auth), isNull);

    gate.complete();

    await operation;

    expect(AuthNavigation.destinationFor(auth), AppRoutes.main);
  });

  testWidgets('Login without zone has no provisional bypass', (tester) async {
    await tester.pumpWidget(
      TopicosCiudadanoApp(
        createDependencies: () => AppDependencies.injected(
          repository: LoginTestRepository(zoneId: null),
          storage: TestTokenStorage(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    final login = find.text('Iniciar sesión');

    await tester.ensureVisible(login);
    await tester.tap(login);
    await tester.pumpAndSettle();

    await fillLoginForm(tester);
    await submitLoginForm(tester);
    await tester.pumpAndSettle();

    expect(find.byType(ZonePage), findsOneWidget);

    expect(find.text('Confirmar zona (provisional)'), findsNothing);

    expect(find.byType(NavigationBar), findsNothing);

    final auth = AuthScope.read(tester.element(find.byType(ZonePage)));

    expect(auth.isAuthenticated, isTrue);
    expect(auth.needsZone, isTrue);
    expect(auth.citizen!.zoneId, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Registration cannot skip required zone', (tester) async {
    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: createRegisterTestDependencies),
    );

    await tester.pumpAndSettle();

    final register = find.text('Crear cuenta');

    await tester.ensureVisible(register);
    await tester.tap(register);
    await tester.pumpAndSettle();

    await fillRegisterForm(tester);
    await submitRegisterForm(tester);
    await tester.pumpAndSettle();

    expect(find.byType(ZonePage), findsOneWidget);

    expect(find.text('Confirmar zona (provisional)'), findsNothing);

    expect(find.byType(NavigationBar), findsNothing);

    final context = tester.element(find.byType(ZonePage));

    expect(Navigator.of(context).canPop(), isFalse);

    expect(AuthScope.read(context).needsZone, isTrue);

    expect(tester.takeException(), isNull);
  });
}
