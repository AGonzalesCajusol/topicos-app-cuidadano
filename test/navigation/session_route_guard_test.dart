import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/main.dart';
import 'package:topicos_ciudadano/app/app_dependencies.dart';

import 'package:topicos_ciudadano/core/navigation/app_router.dart';
import 'package:topicos_ciudadano/core/navigation/auth_route_policy.dart';
import 'package:topicos_ciudadano/core/navigation/session_route_guard.dart';
import 'package:topicos_ciudadano/core/network/api_exception.dart';

import 'package:topicos_ciudadano/features/auth/data/models/citizen_model.dart';
import 'package:topicos_ciudadano/features/auth/presentation/auth_scope.dart';
import 'package:topicos_ciudadano/features/welcome/presentation/welcome_page.dart';
import 'package:topicos_ciudadano/features/zone/presentation/zone_page.dart';

import '../support/test_dependencies.dart';

const _protectedRoutes = <String>[
  AppRoutes.main,
  AppRoutes.programming,
  AppRoutes.programmingDetail,
  AppRoutes.tracking,
  AppRoutes.historyDetail,
  AppRoutes.rating,
];

class _PendingProfileRepository extends NoNetworkRepository {
  final gate = Completer<CitizenModel>();

  @override
  Future<CitizenModel> profile({required String token}) {
    return gate.future;
  }
}

class _LogoutGateRepository extends LoginTestRepository {
  final logoutGate = Completer<void>();

  int logoutCalls = 0;

  @override
  Future<void> logout({required String token}) async {
    logoutCalls++;

    await logoutGate.future;
  }
}

CitizenModel _citizen(int? zoneId) {
  return CitizenModel.fromJson({
    'id': 1,
    'dni': '00000001',
    'first_name': 'Ciudadano',
    'last_name': 'Prueba',
    'full_name': 'Ciudadano Prueba',
    'email': 'ciudadano@example.com',
    'zone_id': zoneId,
  });
}

NavigatorState _navigator(WidgetTester tester) {
  return tester.state<NavigatorState>(find.byType(Navigator));
}

Future<void> _push(WidgetTester tester, String route) async {
  unawaited(_navigator(tester).pushNamed<void>(route));

  await tester.pumpAndSettle();
}

Future<void> _signIn(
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

  final login = find.text('Iniciar sesión');

  await tester.ensureVisible(login);
  await tester.tap(login);
  await tester.pumpAndSettle();

  await fillLoginForm(tester);
  await submitLoginForm(tester);
  await tester.pumpAndSettle();
}

void _expectDestination(WidgetTester tester, Type pageType, String route) {
  final finder = find.byType(pageType);

  expect(finder, findsOneWidget);

  final context = tester.element(finder);

  expect(ModalRoute.of(context)?.settings.name, route);

  expect(Navigator.of(context).canPop(), isFalse);

  expect(tester.takeException(), isNull);
}

void main() {
  test('Initial and recovery states deny internal routes', () async {
    final dependencies = AppDependencies.injected(
      repository: NoNetworkRepository(),
      storage: TestTokenStorage(token: 'saved-token'),
    );

    addTearDown(dependencies.dispose);

    final auth = dependencies.auth;

    final restricted = [
      ..._protectedRoutes,
      AppRoutes.zone,
      AppRoutes.login,
      AppRoutes.register,
    ];

    for (final route in restricted) {
      expect(AuthRoutePolicy.canOpen(route, auth), isFalse);
    }

    expect(AuthRoutePolicy.canOpen(AppRoutes.welcome, auth), isTrue);

    await auth.restoreSession();

    for (final route in restricted) {
      expect(AuthRoutePolicy.canOpen(route, auth), isFalse);
    }

    expect(AuthRoutePolicy.canOpen('/unknown', auth), isFalse);
  });

  testWidgets('Guest cannot open protected routes directly', (tester) async {
    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: createTestDependencies),
    );

    await tester.pumpAndSettle();

    for (final route in [..._protectedRoutes, AppRoutes.zone]) {
      await _push(tester, route);

      _expectDestination(tester, WelcomePage, AppRoutes.welcome);

      expect(
        find.byType(MainNavigationPage, skipOffstage: false),
        findsNothing,
      );

      expect(find.byType(ZonePage, skipOffstage: false), findsNothing);
    }
  });

  testWidgets('Citizen without zone cannot enter internal routes', (
    tester,
  ) async {
    await _signIn(
      tester,
      LoginTestRepository(zoneId: null),
      TestTokenStorage(),
    );

    for (final route in [
      ..._protectedRoutes,
      AppRoutes.login,
      AppRoutes.register,
      AppRoutes.welcome,
    ]) {
      await _push(tester, route);

      _expectDestination(tester, ZonePage, AppRoutes.zone);

      expect(find.byType(NavigationBar), findsNothing);

      final auth = AuthScope.read(tester.element(find.byType(ZonePage)));

      expect(auth.isAuthenticated, isTrue);
      expect(auth.needsZone, isTrue);
    }
  });

  testWidgets('Citizen with zone cannot reopen guest routes', (tester) async {
    await _signIn(tester, LoginTestRepository(zoneId: 5), TestTokenStorage());

    for (final route in [
      AppRoutes.login,
      AppRoutes.register,
      AppRoutes.zone,
      AppRoutes.welcome,
    ]) {
      await _push(tester, route);

      _expectDestination(tester, MainNavigationPage, AppRoutes.main);

      expect(find.byType(WelcomePage), findsNothing);

      expect(find.byType(ZonePage), findsNothing);
    }
  });

  testWidgets('Authorized citizen can open internal routes', (tester) async {
    await _signIn(tester, LoginTestRepository(zoneId: 5), TestTokenStorage());

    for (final route in _protectedRoutes.skip(1)) {
      await _push(tester, route);

      final finder = find.byType(SessionRouteGuard);

      expect(finder, findsOneWidget);

      final guard = tester.widget<SessionRouteGuard>(finder);

      expect(guard.routeName, route);

      expect(find.text('Verificando acceso...'), findsNothing);

      expect(_navigator(tester).canPop(), isTrue);

      _navigator(tester).pop();

      await tester.pumpAndSettle();

      _expectDestination(tester, MainNavigationPage, AppRoutes.main);
    }
  });

  testWidgets('Protected route waits for session restoration', (tester) async {
    final repository = _PendingProfileRepository();

    await tester.pumpWidget(
      TopicosCiudadanoApp(
        createDependencies: () => AppDependencies.injected(
          repository: repository,
          storage: TestTokenStorage(token: 'saved-token'),
        ),
      ),
    );

    await tester.pump();

    unawaited(_navigator(tester).pushNamed<void>(AppRoutes.main));

    await tester.pump();

    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(MainNavigationPage), findsNothing);

    expect(find.text('Verificando acceso...'), findsOneWidget);

    repository.gate.complete(_citizen(null));

    await tester.pumpAndSettle();

    _expectDestination(tester, ZonePage, AppRoutes.zone);
  });

  testWidgets('Restoration failure redirects to recovery', (tester) async {
    final repository = _PendingProfileRepository();

    final storage = TestTokenStorage(token: 'saved-token');

    await tester.pumpWidget(
      TopicosCiudadanoApp(
        createDependencies: () =>
            AppDependencies.injected(repository: repository, storage: storage),
      ),
    );

    await tester.pump();

    unawaited(_navigator(tester).pushNamed<void>(AppRoutes.tracking));

    await tester.pump();

    repository.gate.completeError(
      const ApiException(
        type: ApiErrorType.connection,
        message: 'Sin conexión.',
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('No pudimos verificar tu sesión'), findsOneWidget);

    expect(find.text('Reintentar'), findsOneWidget);

    expect(storage.token, 'saved-token');
    expect(storage.deletes, 0);

    expect(_navigator(tester).canPop(), isFalse);

    expect(tester.takeException(), isNull);
  });

  testWidgets('Logout invalidates already opened protected routes', (
    tester,
  ) async {
    final repository = _LogoutGateRepository();

    final storage = TestTokenStorage();

    await _signIn(tester, repository, storage);

    final auth = AuthScope.read(
      tester.element(find.byType(MainNavigationPage)),
    );

    final logout = auth.logout();

    await tester.pump();

    unawaited(_navigator(tester).pushNamed<void>(AppRoutes.tracking));

    await tester.pump();

    await tester.pump(const Duration(milliseconds: 400));

    expect(repository.logoutCalls, 1);

    repository.logoutGate.complete();

    await tester.pumpAndSettle();

    await logout;

    _expectDestination(tester, WelcomePage, AppRoutes.welcome);

    expect(storage.token, isNull);
    expect(storage.deletes, 1);
    expect(auth.isAuthenticated, isFalse);

    expect(find.byType(MainNavigationPage, skipOffstage: false), findsNothing);

    expect(find.byType(SessionRouteGuard, skipOffstage: false), findsNothing);
  });
}
