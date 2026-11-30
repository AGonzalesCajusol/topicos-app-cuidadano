import '../../support/test_dependencies.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/core/theme/app_theme.dart';
import 'package:topicos_ciudadano/features/auth/presentation/login_page.dart';
import 'package:topicos_ciudadano/features/auth/presentation/register_page.dart';

Widget buildApp(Widget page) {
  return MaterialApp(theme: AppTheme.light, home: page);
}

Future<void> tapSubmit(WidgetTester tester, String label) async {
  final button = find.widgetWithText(FilledButton, label);

  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> enterField(WidgetTester tester, int index, String value) async {
  final field = find.byType(TextFormField).at(index);

  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pumpAndSettle();
}

void main() {
  group('LoginPage', () {
    testWidgets('renders login form', (tester) async {
      await tester.pumpWidget(buildApp(const TestAuthHost(child: LoginPage())));
      await tester.pumpAndSettle();

      expect(find.byType(TextFormField), findsNWidgets(2));

      expect(find.text('Iniciar sesión'), findsOneWidget);

      expect(find.text('Pantalla provisional en desarrollo'), findsNothing);

      expect(tester.takeException(), isNull);
    });

    testWidgets('validates required fields', (tester) async {
      await tester.pumpWidget(buildApp(const TestAuthHost(child: LoginPage())));
      await tester.pumpAndSettle();

      await tapSubmit(tester, 'Iniciar sesión');

      expect(find.text('Ingresa tu correo electrónico.'), findsOneWidget);

      expect(find.text('Ingresa tu contraseña.'), findsOneWidget);
    });

    testWidgets('rejects invalid email', (tester) async {
      await tester.pumpWidget(buildApp(const TestAuthHost(child: LoginPage())));
      await tester.pumpAndSettle();

      await enterField(tester, 0, 'correo-invalido');
      await enterField(tester, 1, 'Password123!');

      await tapSubmit(tester, 'Iniciar sesión');

      expect(
        find.text('Ingresa un correo electrónico válido.'),
        findsOneWidget,
      );
    });
  });

  group('RegisterPage', () {
    testWidgets('renders registration form', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));

      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        buildApp(const TestAuthHost(child: RegisterPage())),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TextFormField), findsNWidgets(6));

      await tester.ensureVisible(
        find.widgetWithText(FilledButton, 'Crear cuenta'),
      );

      await tester.pumpAndSettle();

      expect(find.text('Crear cuenta'), findsOneWidget);

      expect(find.text('Pantalla provisional en desarrollo'), findsNothing);

      expect(tester.takeException(), isNull);
    });

    testWidgets('rejects incomplete DNI', (tester) async {
      await tester.pumpWidget(
        buildApp(const TestAuthHost(child: RegisterPage())),
      );
      await tester.pumpAndSettle();

      await enterField(tester, 0, '1234567');

      await tapSubmit(tester, 'Crear cuenta');

      expect(find.text('El DNI debe contener 8 dígitos.'), findsOneWidget);
    });

    testWidgets('rejects different passwords', (tester) async {
      await tester.pumpWidget(
        buildApp(const TestAuthHost(child: RegisterPage())),
      );
      await tester.pumpAndSettle();

      await enterField(tester, 0, '01234567');
      await enterField(tester, 1, 'Ciudadano');
      await enterField(tester, 2, 'Prueba');
      await enterField(tester, 3, 'correo@example.com');
      await enterField(tester, 4, 'Password123!');
      await enterField(tester, 5, 'Different123!');

      await tapSubmit(tester, 'Crear cuenta');

      expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
    });
  });
}
