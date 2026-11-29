import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/main.dart';

Future<void> tapLabel(WidgetTester tester, String label) async {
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
  await tester.pumpWidget(const TopicosCiudadanoApp());

  await tapLabel(tester, 'Iniciar sesión');
  await tapLabel(tester, 'Continuar (provisional)');
  await tapLabel(tester, 'Confirmar zona (provisional)');
}

Future<void> selectTab(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(NavigationDestination, label));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Android back returns login to welcome', (tester) async {
    await tester.pumpWidget(const TopicosCiudadanoApp());

    await tapLabel(tester, 'Iniciar sesión');
    await pressBack(tester);

    expect(find.text('Bienvenida'), findsOneWidget);
  });

  testWidgets('Visible back button returns register to welcome', (
    tester,
  ) async {
    await tester.pumpWidget(const TopicosCiudadanoApp());

    await tapLabel(tester, 'Crear cuenta');

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.text('Bienvenida'), findsOneWidget);
  });

  testWidgets('Zone back returns to authentication', (tester) async {
    await tester.pumpWidget(const TopicosCiudadanoApp());

    await tapLabel(tester, 'Iniciar sesión');
    await tapLabel(tester, 'Continuar (provisional)');
    await pressBack(tester);

    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Mi zona'), findsNothing);
  });

  testWidgets('Tracking returns through programming screens', (tester) async {
    await enterMain(tester);

    await tapLabel(tester, 'Mis programaciones');
    await tapLabel(tester, 'Ver detalle de programación');
    await tapLabel(tester, 'Ver seguimiento');

    await pressBack(tester);

    expect(find.text('Detalle de programación'), findsOneWidget);

    await pressBack(tester);

    expect(find.text('Ver detalle de programación'), findsOneWidget);

    await pressBack(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets('Back from history and profile returns to home', (tester) async {
    await enterMain(tester);

    await selectTab(tester, 'Historial');
    await pressBack(tester);

    expect(find.text('Mis programaciones'), findsOneWidget);

    await selectTab(tester, 'Perfil');
    await pressBack(tester);

    expect(find.text('Mis programaciones'), findsOneWidget);
  });

  testWidgets('Home back requests exit confirmation', (tester) async {
    await enterMain(tester);

    final context = tester.element(find.byType(NavigationBar));

    expect(Navigator.of(context).canPop(), isFalse);

    await pressBack(tester);

    expect(find.text('¿Salir de TOPICOS?'), findsOneWidget);

    await tapLabel(tester, 'Cancelar');

    expect(find.text('¿Salir de TOPICOS?'), findsNothing);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Mis programaciones'), findsOneWidget);
  });
}
