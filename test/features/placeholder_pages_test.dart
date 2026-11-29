import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:topicos_ciudadano/core/theme/app_theme.dart';

import 'package:topicos_ciudadano/features/welcome/presentation/welcome_page.dart';
import 'package:topicos_ciudadano/features/auth/presentation/login_page.dart';
import 'package:topicos_ciudadano/features/auth/presentation/register_page.dart';
import 'package:topicos_ciudadano/features/zone/presentation/zone_page.dart';
import 'package:topicos_ciudadano/features/home/presentation/home_page.dart';
import 'package:topicos_ciudadano/features/programming/presentation/programming_list_page.dart';
import 'package:topicos_ciudadano/features/programming/presentation/programming_detail_page.dart';
import 'package:topicos_ciudadano/features/tracking/presentation/tracking_page.dart';
import 'package:topicos_ciudadano/features/rating/presentation/rating_page.dart';
import 'package:topicos_ciudadano/features/history/presentation/history_list_page.dart';
import 'package:topicos_ciudadano/features/history/presentation/history_detail_page.dart';
import 'package:topicos_ciudadano/features/profile/presentation/profile_page.dart';

void main() {
  final pages = <String, Widget>{
    'Bienvenida': const WelcomePage(),
    'Iniciar sesión': const LoginPage(),
    'Crear cuenta': const RegisterPage(),
    'Mi zona': const ZonePage(),
    'Inicio': const HomePage(),
    'Mis programaciones': const ProgrammingListPage(),
    'Detalle de programación': const ProgrammingDetailPage(),
    'Seguimiento del recorrido': const TrackingPage(),
    'Calificar servicio': const RatingPage(),
    'Historial': const HistoryListPage(),
    'Detalle del recorrido': const HistoryDetailPage(),
    'Mi perfil': const ProfilePage(),
  };
  for (final entry in pages.entries) {
    testWidgets('Renders ${entry.key}', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));

      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: entry.value),
      );

      expect(find.text(entry.key), findsOneWidget);
      expect(find.text('Pantalla provisional en desarrollo'), findsOneWidget);

      expect(tester.takeException(), isNull);
    });
  }
}
