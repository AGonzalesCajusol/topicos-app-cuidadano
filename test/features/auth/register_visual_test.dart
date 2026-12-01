import '../../support/test_dependencies.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/main.dart';
import 'package:topicos_ciudadano/core/theme/app_theme.dart';
import 'package:topicos_ciudadano/features/auth/presentation/login_page.dart';
import 'package:topicos_ciudadano/features/auth/presentation/register_page.dart';
import 'package:topicos_ciudadano/features/auth/presentation/widgets/auth_intro.dart';
import 'package:topicos_ciudadano/features/auth/presentation/widgets/auth_section_header.dart';
import 'package:topicos_ciudadano/features/welcome/presentation/welcome_page.dart';
import 'package:topicos_ciudadano/shared/widgets/app_button.dart';
import 'package:topicos_ciudadano/shared/widgets/app_text_field.dart';

void main() {
  testWidgets('Register uses the new visual identity', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const TestAuthHost(child: RegisterPage()),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(AuthIntro), findsOneWidget);

    expect(find.byType(AuthSectionHeader), findsNWidgets(2));

    expect(find.text('Datos personales'), findsOneWidget);

    expect(find.text('Datos de acceso'), findsOneWidget);

    final fields = tester
        .widgetList<AppTextField>(find.byType(AppTextField))
        .toList();

    expect(fields.length, 6);

    expect(fields.every((field) => field.labelAbove), isTrue);

    final button = tester.widget<AppButton>(find.byType(AppButton));

    expect(button.icon, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Register returns to login without stacking pages', (
    tester,
  ) async {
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

    final backToLogin = find.text('Inicia sesión');

    await tester.ensureVisible(backToLogin);
    await tester.tap(backToLogin);
    await tester.pumpAndSettle();

    expect(find.byType(LoginPage), findsOneWidget);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Register supports small screens', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const TestAuthHost(child: RegisterPage()),
      ),
    );

    await tester.pumpAndSettle();

    final button = find.widgetWithText(FilledButton, 'Crear cuenta');

    await tester.ensureVisible(button);
    await tester.pumpAndSettle();

    expect(button.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Register supports increased text size', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(1.5)),
            child: child!,
          );
        },
        home: const TestAuthHost(child: RegisterPage()),
      ),
    );

    await tester.pumpAndSettle();

    final button = find.widgetWithText(FilledButton, 'Crear cuenta');

    await tester.ensureVisible(button);
    await tester.pumpAndSettle();

    expect(button.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
