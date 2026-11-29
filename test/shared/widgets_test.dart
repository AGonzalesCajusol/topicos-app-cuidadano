import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/shared/widgets/app_button.dart';
import 'package:topicos_ciudadano/shared/widgets/app_text_field.dart';
import 'package:topicos_ciudadano/shared/widgets/app_card.dart';
import 'package:topicos_ciudadano/shared/widgets/app_state_view.dart';

Widget buildApp(Widget child) {
  return MaterialApp(home: Scaffold(body: child));
}

void main() {
  testWidgets('AppButton executes its action', (tester) async {
    var pressed = false;

    await tester.pumpWidget(
      buildApp(AppButton(label: 'Continuar', onPressed: () => pressed = true)),
    );

    await tester.tap(find.text('Continuar'));
    expect(pressed, isTrue);
  });

  testWidgets('AppButton is disabled while loading', (tester) async {
    await tester.pumpWidget(
      buildApp(
        AppButton(label: 'Guardando', isLoading: true, onPressed: () {}),
      ),
    );

    final button = tester.widget<FilledButton>(find.byType(FilledButton));

    expect(button.onPressed, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('AppTextField accepts text', (tester) async {
    var value = '';

    await tester.pumpWidget(
      buildApp(
        AppTextField(label: 'Correo', onChanged: (text) => value = text),
      ),
    );

    await tester.enterText(find.byType(TextFormField), 'correo@ejemplo.com');

    expect(value, 'correo@ejemplo.com');
  });

  testWidgets('AppCard executes tap action', (tester) async {
    var pressed = false;

    await tester.pumpWidget(
      buildApp(
        AppCard(onTap: () => pressed = true, child: const Text('Programacion')),
      ),
    );

    await tester.tap(find.text('Programacion'));
    expect(pressed, isTrue);
  });

  testWidgets('AppStateView displays empty state', (tester) async {
    await tester.pumpWidget(
      buildApp(const AppStateView.empty(title: 'Sin programaciones')),
    );

    expect(find.text('Sin programaciones'), findsOneWidget);
  });

  testWidgets('AppStateView executes retry action', (tester) async {
    var retried = false;

    await tester.pumpWidget(
      buildApp(
        AppStateView.error(
          title: 'Error de conexion',
          onRetry: () => retried = true,
        ),
      ),
    );

    await tester.tap(find.text('Volver a intentar'));
    expect(retried, isTrue);
  });

  testWidgets('AppStateView displays loading indicator', (tester) async {
    await tester.pumpWidget(buildApp(const AppStateView.loading()));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
