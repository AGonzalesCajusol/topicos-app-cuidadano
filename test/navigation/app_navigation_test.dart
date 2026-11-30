import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/main.dart';
import 'package:topicos_ciudadano/features/tracking/presentation/tracking_page.dart';
import 'package:topicos_ciudadano/features/rating/presentation/rating_page.dart';
import 'package:topicos_ciudadano/features/zone/presentation/zone_page.dart';
import 'package:topicos_ciudadano/features/profile/presentation/profile_page.dart';
import 'package:topicos_ciudadano/features/auth/presentation/auth_scope.dart';

import '../support/test_dependencies.dart';
import '../support/register_test_support.dart';

Future<void> tapLabel(WidgetTester tester, String label) async {
  await tester.pumpAndSettle();

  final finder = find.text(label);

  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> enterMain(WidgetTester tester) async {
  await tester.pumpWidget(
    TopicosCiudadanoApp(createDependencies: createLoginTestDependencies),
  );

  await tapLabel(tester, 'Iniciar sesión');
  await fillLoginForm(tester);
  await submitLoginForm(tester);
  await tester.pumpAndSettle();
}

Future<void> selectTab(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(NavigationDestination, label));

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Login flow reaches main navigation', (tester) async {
    await enterMain(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('Registration reaches zone selection', (tester) async {
    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: createRegisterTestDependencies),
    );

    await tapLabel(tester, 'Crear cuenta');
    await fillRegisterForm(tester);
    await submitRegisterForm(tester);
    await tester.pumpAndSettle();

    expect(find.byType(ZonePage), findsOneWidget);

    final auth = AuthScope.read(tester.element(find.byType(ZonePage)));

    expect(auth.isAuthenticated, isTrue);
    expect(auth.needsZone, isTrue);
  });

  testWidgets('Programming flow reaches tracking', (tester) async {
    await enterMain(tester);

    await tapLabel(tester, 'Mis programaciones');

    await tapLabel(tester, 'Ver detalle de programación');

    await tapLabel(tester, 'Ver seguimiento');

    expect(find.byType(TrackingPage), findsOneWidget);
  });

  testWidgets('History flow reaches rating', (tester) async {
    await enterMain(tester);
    await selectTab(tester, 'Historial');

    await tapLabel(tester, 'Ver detalle del recorrido');

    await tapLabel(tester, 'Calificar servicio');

    expect(find.byType(RatingPage), findsOneWidget);
  });

  testWidgets('Authenticated citizen can open profile', (tester) async {
    await enterMain(tester);
    await selectTab(tester, 'Perfil');

    expect(find.byType(ProfilePage), findsOneWidget);

    final auth = AuthScope.read(tester.element(find.byType(ProfilePage)));

    expect(auth.isAuthenticated, isTrue);
    expect(auth.citizen, isNotNull);
  });
}
