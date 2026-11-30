import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:topicos_ciudadano/core/theme/app_theme.dart';
import 'package:topicos_ciudadano/features/auth/presentation/widgets/auth_brand.dart';
import 'package:topicos_ciudadano/features/welcome/presentation/welcome_page.dart';
import 'package:topicos_ciudadano/shared/widgets/app_button.dart';

void main() {
  testWidgets('WelcomePage displays application identity', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const WelcomePage()),
    );
    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsOneWidget);

    expect(find.byType(AuthBrand), findsOneWidget);

    expect(find.text('TOPICOS'), findsOneWidget);

    expect(find.text('CIUDADANO'), findsOneWidget);

    expect(find.text('TOPICOS Ciudadano V2'), findsOneWidget);
  });

  testWidgets('WelcomePage displays service information', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const WelcomePage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Una ciudad más limpia'), findsOneWidget);

    expect(
      find.text(
        'Consulta los servicios de recolección '
        'y conoce el recorrido en tu zona.',
      ),
      findsOneWidget,
    );

    expect(find.text('Pantalla provisional en desarrollo'), findsNothing);
  });

  testWidgets('WelcomePage executes authentication actions', (tester) async {
    var loginPressed = false;
    var registerPressed = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: WelcomePage(
          actions: [
            AppButton(
              label: 'Iniciar sesión',
              onPressed: () {
                loginPressed = true;
              },
            ),
            AppButton(
              label: 'Crear cuenta',
              isOutlined: true,
              onPressed: () {
                registerPressed = true;
              },
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Iniciar sesión'));

    await tester.tap(find.text('Iniciar sesión'));

    await tester.pumpAndSettle();

    expect(loginPressed, isTrue);

    await tester.ensureVisible(find.text('Crear cuenta'));

    await tester.tap(find.text('Crear cuenta'));

    await tester.pumpAndSettle();

    expect(registerPressed, isTrue);
  });

  testWidgets('WelcomePage supports small screens', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 360));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: WelcomePage(
          actions: [
            AppButton(label: 'Iniciar sesión', onPressed: () {}),
            AppButton(
              label: 'Crear cuenta',
              isOutlined: true,
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SingleChildScrollView), findsOneWidget);

    await tester.ensureVisible(find.text('Crear cuenta'));

    await tester.pumpAndSettle();

    expect(find.text('Crear cuenta').hitTestable(), findsOneWidget);

    expect(tester.takeException(), isNull);
  });

  testWidgets('WelcomePage supports increased text size', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));

    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) {
          return MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          );
        },
        home: const WelcomePage(),
      ),
    );

    await tester.ensureVisible(find.text('TOPICOS Ciudadano V2'));

    await tester.pumpAndSettle();

    expect(find.text('TOPICOS Ciudadano V2'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
