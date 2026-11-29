import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/main.dart';

Future<void> tapLabel(WidgetTester tester, String label) async {
  final finder = find.text(label);
  await tester.ensureVisible(finder);
  await tester.tap(finder);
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
  testWidgets('Login flow reaches main navigation', (tester) async {
    await enterMain(tester);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Mis programaciones'), findsOneWidget);
  });

  testWidgets('Register flow reaches main navigation', (tester) async {
    await tester.pumpWidget(const TopicosCiudadanoApp());

    await tapLabel(tester, 'Crear cuenta');
    await tapLabel(tester, 'Continuar (provisional)');
    await tapLabel(tester, 'Confirmar zona (provisional)');

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('Mis programaciones'), findsOneWidget);
  });

  testWidgets('Programming flow reaches tracking', (tester) async {
    await enterMain(tester);

    await tapLabel(tester, 'Mis programaciones');
    await tapLabel(tester, 'Ver detalle de programación');
    await tapLabel(tester, 'Ver seguimiento');

    expect(find.text('Seguimiento del recorrido'), findsOneWidget);
  });

  testWidgets('History flow reaches rating', (tester) async {
    await enterMain(tester);

    await selectTab(tester, 'Historial');
    await tapLabel(tester, 'Ver detalle del recorrido');
    await tapLabel(tester, 'Calificar servicio');

    expect(find.text('Calificar servicio'), findsOneWidget);
  });

  testWidgets('Profile flow returns to welcome', (tester) async {
    await enterMain(tester);

    await selectTab(tester, 'Perfil');
    await tapLabel(tester, 'Cerrar sesión (provisional)');

    expect(find.text('Bienvenida'), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });
}
