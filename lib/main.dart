import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'core/navigation/app_router.dart';

void main() {
  runApp(const TopicosCiudadanoApp());
}

class TopicosCiudadanoApp extends StatelessWidget {
  const TopicosCiudadanoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TOPICOS Ciudadano',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: AppRoutes.welcome,
      routes: AppRouter.routes,
    );
  }
}
