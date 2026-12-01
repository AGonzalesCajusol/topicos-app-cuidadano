import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/main.dart';
import 'package:topicos_ciudadano/app/app_dependencies.dart';
import 'package:topicos_ciudadano/core/storage/secure_storage_service.dart';

import 'package:topicos_ciudadano/features/auth/application/auth_controller.dart';
import 'package:topicos_ciudadano/features/auth/data/repositories/auth_repository.dart';
import 'package:topicos_ciudadano/features/auth/presentation/auth_scope.dart';
import 'package:topicos_ciudadano/features/auth/presentation/login_page.dart';
import 'package:topicos_ciudadano/features/welcome/presentation/welcome_page.dart';

class _UnusedRepository implements AuthRepository {
  int calls = 0;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    calls++;

    throw StateError('No se esperaba una solicitud al repositorio.');
  }
}

class _MemoryStorage implements TokenStorage {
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

void main() {
  testWidgets('Application shares one AuthController across routes', (
    tester,
  ) async {
    final repository = _UnusedRepository();
    final storage = _MemoryStorage();

    var factoryCalls = 0;

    AppDependencies createDependencies() {
      factoryCalls++;

      return AppDependencies.injected(repository: repository, storage: storage);
    }

    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: createDependencies),
    );

    await tester.pumpAndSettle();

    final welcomeContext = tester.element(find.byType(WelcomePage));

    final controller = AuthScope.read(welcomeContext);

    expect(factoryCalls, 1);
    expect(controller.status, AuthStatus.unauthenticated);

    final loginButton = find.text('Iniciar sesión');

    await tester.ensureVisible(loginButton);
    await tester.tap(loginButton);
    await tester.pumpAndSettle();

    final loginContext = tester.element(find.byType(LoginPage));

    expect(identical(controller, AuthScope.read(loginContext)), isTrue);

    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: createDependencies),
    );

    await tester.pumpAndSettle();

    expect(factoryCalls, 1);
    expect(repository.calls, 0);
    expect(storage.reads, 1);
    expect(storage.writes, 0);
    expect(storage.deletes, 0);

    await tester.pumpWidget(const SizedBox.shrink());

    expect(() => controller.addListener(() {}), throwsFlutterError);

    expect(tester.takeException(), isNull);
  });

  testWidgets('AuthScope watch reacts to controller changes', (tester) async {
    final repository = _UnusedRepository();
    final storage = _MemoryStorage();

    final dependencies = AppDependencies.injected(
      repository: repository,
      storage: storage,
    );

    addTearDown(dependencies.dispose);

    await tester.pumpWidget(
      AuthScope(
        controller: dependencies.auth,
        child: MaterialApp(
          home: Builder(
            builder: (context) {
              final auth = AuthScope.watch(context);

              return Scaffold(body: Text(auth.status.name));
            },
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('initial'), findsOneWidget);

    await dependencies.auth.restoreSession();

    await tester.pumpAndSettle();

    expect(find.text('unauthenticated'), findsOneWidget);

    expect(storage.reads, 1);
    expect(repository.calls, 0);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
