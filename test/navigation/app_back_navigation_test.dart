import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/main.dart';
import 'package:topicos_ciudadano/features/auth/presentation/login_page.dart';
import 'package:topicos_ciudadano/features/auth/presentation/register_page.dart';
import 'package:topicos_ciudadano/features/welcome/presentation/welcome_page.dart';
import 'package:topicos_ciudadano/features/zone/presentation/zone_page.dart';
import 'package:topicos_ciudadano/features/programming/presentation/programming_list_page.dart';
import 'package:topicos_ciudadano/features/programming/presentation/programming_detail_page.dart';
import 'package:topicos_ciudadano/features/tracking/presentation/tracking_page.dart';

import '../support/test_dependencies.dart';
import '../support/register_test_support.dart';

Future<void> tapLabel(WidgetTester tester, String label) async {
  await tester.pumpAndSettle();

  final finder = find.text(label);

  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> pressBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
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
  testWidgets('Android back returns login to welcome', (tester) async {
    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: createTestDependencies),
    );

    await tapLabel(tester, 'Iniciar sesión');

    expect(find.byType(LoginPage), findsOneWidget);

    await pressBack(tester);

    expect(find.byType(WelcomePage), findsOneWidget);
  });

  testWidgets('Visible back button returns register to welcome', (
    tester,
  ) async {
    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: createTestDependencies),
    );

    await tapLabel(tester, 'Crear cuenta');

    expect(find.byType(RegisterPage), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsOneWidget);
  });

  testWidgets('Successful registration clears authentication stack', (
    tester,
  ) async {
    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: createRegisterTestDependencies),
    );

    await tapLabel(tester, 'Crear cuenta');
    await fillRegisterForm(tester);
    await submitRegisterForm(tester);
    await tester.pumpAndSettle();

    expect(find.byType(ZonePage), findsOneWidget);

    final context = tester.element(find.byType(ZonePage));

    expect(Navigator.of(context).canPop(), isFalse);

    expect(find.byType(RegisterPage, skipOffstage: false), findsNothing);

    expect(find.byType(WelcomePage, skipOffstage: false), findsNothing);
  });

  testWidgets('Tracking returns through programming screens', (tester) async {
    await enterMain(tester);
    await tapLabel(tester, 'Mis programaciones');

    await tapLabel(tester, 'Ver detalle de programación');

    await tapLabel(tester, 'Ver seguimiento');

    expect(find.byType(TrackingPage), findsOneWidget);

    await pressBack(tester);

    expect(find.byType(ProgrammingDetailPage), findsOneWidget);

    await pressBack(tester);

    expect(find.byType(ProgrammingListPage), findsOneWidget);

    await pressBack(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('Back from history and profile returns to home', (tester) async {
    await enterMain(tester);

    for (final label in ['Historial', 'Perfil']) {
      await selectTab(tester, label);
      await pressBack(tester);

      final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));

      expect(bar.selectedIndex, 0);
    }
  });

  testWidgets('Home back requests exit confirmation', (tester) async {
    await enterMain(tester);
    await pressBack(tester);

    expect(find.byType(AlertDialog), findsOneWidget);

    expect(find.text('¿Salir de TOPICOS?'), findsOneWidget);

    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);

    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
