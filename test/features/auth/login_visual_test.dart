import '../../support/test_dependencies.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/main.dart';
import 'package:topicos_ciudadano/core/theme/app_theme.dart';
import 'package:topicos_ciudadano/features/auth/presentation/login_page.dart';
import 'package:topicos_ciudadano/features/auth/presentation/register_page.dart';
import 'package:topicos_ciudadano/features/auth/presentation/widgets/auth_intro.dart';
import 'package:topicos_ciudadano/shared/widgets/app_button.dart';
import 'package:topicos_ciudadano/shared/widgets/app_text_field.dart';

void main() {
  testWidgets('Login uses the new visual identity', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const TestAuthHost(child: LoginPage()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(AuthIntro), findsOneWidget);

    expect(find.text('Bienvenido de vuelta.'), findsOneWidget);

    final fields = tester
        .widgetList<AppTextField>(find.byType(AppTextField))
        .toList();

    expect(fields.length, 2);
    expect(fields.every((field) => field.labelAbove), isTrue);

    final button = tester.widget<AppButton>(find.byType(AppButton));

    expect(button.icon, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Login opens the registration page', (tester) async {
    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: createTestDependencies),
    );

    await tester.pumpAndSettle();

    final login = find.text('Iniciar sesión');

    await tester.ensureVisible(login);
    await tester.tap(login);
    await tester.pumpAndSettle();

    final register = find.text('Regístrate aquí');

    await tester.ensureVisible(register);
    await tester.tap(register);
    await tester.pumpAndSettle();

    expect(find.byType(RegisterPage), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('Login supports small screens', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const TestAuthHost(child: LoginPage()),
      ),
    );

    await tester.pumpAndSettle();

    final button = find.widgetWithText(FilledButton, 'Iniciar sesión');

    await tester.ensureVisible(button);
    await tester.pumpAndSettle();

    expect(button.hitTestable(), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
