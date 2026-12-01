import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/main.dart';
import 'package:topicos_ciudadano/app/app_dependencies.dart';
import 'package:topicos_ciudadano/core/navigation/app_router.dart';
import 'package:topicos_ciudadano/core/network/api_exception.dart';

import 'package:topicos_ciudadano/features/auth/data/models/citizen_model.dart';
import 'package:topicos_ciudadano/features/auth/presentation/auth_scope.dart';
import 'package:topicos_ciudadano/features/welcome/presentation/welcome_page.dart';
import 'package:topicos_ciudadano/features/zone/presentation/zone_page.dart';

import '../../support/test_dependencies.dart';

class _StartupRepository extends NoNetworkRepository {
  _StartupRepository({this.zoneId, this.failure});

  final int? zoneId;
  ApiException? failure;

  int profileCalls = 0;
  String? lastToken;

  @override
  Future<CitizenModel> profile({required String token}) async {
    profileCalls++;
    lastToken = token;

    final error = failure;

    if (error != null) {
      throw error;
    }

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
}

Future<void> _startApp(
  WidgetTester tester,
  _StartupRepository repository,
  TestTokenStorage storage,
) async {
  await tester.pumpWidget(
    TopicosCiudadanoApp(
      createDependencies: () =>
          AppDependencies.injected(repository: repository, storage: storage),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Startup without token shows welcome', (tester) async {
    final repository = _StartupRepository();
    final storage = TestTokenStorage();

    await _startApp(tester, repository, storage);

    expect(find.byType(WelcomePage), findsOneWidget);
    expect(storage.reads, 1);
    expect(repository.profileCalls, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Valid session without zone opens zone page', (tester) async {
    final repository = _StartupRepository();
    final storage = TestTokenStorage(token: 'test-token');

    await _startApp(tester, repository, storage);

    expect(find.byType(ZonePage), findsOneWidget);
    expect(find.byType(WelcomePage), findsNothing);
    expect(repository.profileCalls, 1);
    expect(repository.lastToken, 'test-token');
    expect(storage.deletes, 0);

    final auth = AuthScope.read(tester.element(find.byType(ZonePage)));

    expect(auth.isAuthenticated, isTrue);
    expect(auth.needsZone, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Valid session with zone opens main navigation', (tester) async {
    final repository = _StartupRepository(zoneId: 5);

    final storage = TestTokenStorage(token: 'test-token');

    await _startApp(tester, repository, storage);

    expect(find.byType(MainNavigationPage), findsOneWidget);

    expect(find.byType(NavigationBar), findsOneWidget);

    expect(find.byType(WelcomePage), findsNothing);
    expect(repository.profileCalls, 1);

    final auth = AuthScope.read(
      tester.element(find.byType(MainNavigationPage)),
    );

    expect(auth.isAuthenticated, isTrue);
    expect(auth.citizen!.zoneId, 5);
    expect(auth.needsZone, isFalse);
    expect(tester.takeException(), isNull);
  });

  for (final statusCode in [401, 403]) {
    testWidgets('Rejected token $statusCode returns to welcome', (
      tester,
    ) async {
      final repository = _StartupRepository(
        failure: ApiException(
          type: statusCode == 401
              ? ApiErrorType.unauthorized
              : ApiErrorType.forbidden,
          statusCode: statusCode,
          message: 'Sesión no válida.',
        ),
      );

      final storage = TestTokenStorage(token: 'expired-token');

      await _startApp(tester, repository, storage);

      expect(find.byType(WelcomePage), findsOneWidget);

      expect(storage.token, isNull);
      expect(storage.deletes, 1);
      expect(repository.profileCalls, 1);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Connection failure preserves token and retries', (tester) async {
    final repository = _StartupRepository(
      zoneId: 5,
      failure: const ApiException(
        type: ApiErrorType.connection,
        message: 'No se pudo conectar con el servidor.',
      ),
    );

    final storage = TestTokenStorage(token: 'saved-token');

    await _startApp(tester, repository, storage);

    expect(find.text('No pudimos verificar tu sesión'), findsOneWidget);

    expect(find.text('Reintentar'), findsOneWidget);

    expect(storage.token, 'saved-token');
    expect(storage.deletes, 0);
    expect(repository.profileCalls, 1);
    expect(find.byType(MainNavigationPage), findsNothing);

    repository.failure = null;

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.byType(MainNavigationPage), findsOneWidget);

    expect(repository.profileCalls, 2);
    expect(storage.reads, 2);
    expect(storage.token, 'saved-token');
    expect(tester.takeException(), isNull);
  });
}
