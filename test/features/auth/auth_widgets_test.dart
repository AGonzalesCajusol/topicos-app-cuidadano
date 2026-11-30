import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/core/theme/app_theme.dart';
import 'package:topicos_ciudadano/shared/widgets/app_text_field.dart';
import 'package:topicos_ciudadano/features/auth/presentation/widgets/auth_brand.dart';
import 'package:topicos_ciudadano/features/auth/presentation/widgets/auth_header.dart';
import 'package:topicos_ciudadano/features/auth/presentation/widgets/auth_password_field.dart';
import 'package:topicos_ciudadano/features/auth/presentation/widgets/auth_error_banner.dart';
import 'package:topicos_ciudadano/features/auth/presentation/widgets/auth_scaffold.dart';

Widget buildApp(Widget child) {
  return MaterialApp(
    theme: AppTheme.light,
    home: Scaffold(body: child),
  );
}

void main() {
  testWidgets('AuthBrand displays application identity', (tester) async {
    await tester.pumpWidget(buildApp(const AuthBrand()));

    expect(find.text('TOPICOS'), findsOneWidget);
    expect(find.text('CIUDADANO'), findsOneWidget);

    expect(find.byIcon(Icons.local_shipping_outlined), findsOneWidget);
  });

  testWidgets('AuthHeader displays title and subtitle', (tester) async {
    await tester.pumpWidget(
      buildApp(
        const AuthHeader(
          title: 'Bienvenido',
          subtitle: 'Accede a tu cuenta',
          icon: Icons.person_outline,
        ),
      ),
    );

    expect(find.text('Bienvenido'), findsOneWidget);

    expect(find.text('Accede a tu cuenta'), findsOneWidget);
  });

  testWidgets('password is hidden by default', (tester) async {
    final controller = TextEditingController();

    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildApp(AuthPasswordField(controller: controller)),
    );

    final field = tester.widget<EditableText>(find.byType(EditableText));

    expect(field.obscureText, isTrue);
    expect(field.autocorrect, isFalse);
    expect(field.enableSuggestions, isFalse);
  });

  testWidgets('password visibility can be toggled', (tester) async {
    final controller = TextEditingController();

    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildApp(AuthPasswordField(controller: controller)),
    );

    await tester.enterText(find.byType(TextFormField), 'Password123!');

    await tester.tap(find.byTooltip('Mostrar contraseña'));

    await tester.pump();

    expect(
      tester.widget<EditableText>(find.byType(EditableText)).obscureText,
      isFalse,
    );

    expect(controller.text, 'Password123!');

    await tester.tap(find.byTooltip('Ocultar contraseña'));

    await tester.pump();

    expect(
      tester.widget<EditableText>(find.byType(EditableText)).obscureText,
      isTrue,
    );
  });

  testWidgets('AuthErrorBanner displays its message', (tester) async {
    await tester.pumpWidget(
      buildApp(const AuthErrorBanner(message: 'Credenciales incorrectas.')),
    );

    expect(find.text('Credenciales incorrectas.'), findsOneWidget);
  });

  testWidgets('AuthErrorBanner executes dismiss callback', (tester) async {
    var dismissed = false;

    await tester.pumpWidget(
      buildApp(
        AuthErrorBanner(
          message: 'Error de conexión.',
          onDismiss: () => dismissed = true,
        ),
      ),
    );

    await tester.tap(find.byTooltip('Cerrar mensaje'));

    expect(dismissed, isTrue);
  });

  testWidgets('AppTextField supports input formatters', (tester) async {
    final controller = TextEditingController();

    addTearDown(controller.dispose);

    await tester.pumpWidget(
      buildApp(
        AppTextField(
          label: 'DNI',
          controller: controller,
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(8),
          ],
        ),
      ),
    );

    await tester.enterText(find.byType(TextFormField), '12AB34567890');

    expect(controller.text, '12345678');
  });

  testWidgets('AppTextField displays backend field error', (tester) async {
    await tester.pumpWidget(
      buildApp(
        const AppTextField(
          label: 'Correo electrónico',
          forceErrorText: 'El correo ya está registrado.',
        ),
      ),
    );

    expect(find.text('El correo ya está registrado.'), findsOneWidget);
  });

  testWidgets('AuthScaffold supports small screens', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const AuthScaffold(
          child: Column(
            children: [
              AuthHeader(
                title: 'Crear cuenta',
                subtitle: 'Completa tus datos',
                icon: Icons.person_add_alt_1,
              ),
              SizedBox(height: 650),
              Text('Fin del formulario'),
            ],
          ),
        ),
      ),
    );

    await tester.ensureVisible(find.text('Fin del formulario'));

    await tester.pumpAndSettle();

    expect(find.byType(SingleChildScrollView), findsOneWidget);

    expect(find.byType(BackButton), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
