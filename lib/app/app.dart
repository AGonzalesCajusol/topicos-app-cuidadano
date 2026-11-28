import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'app_router.dart';

class TopicosCiudadanoApp extends StatelessWidget {
  const TopicosCiudadanoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'TOPICOS Ciudadano',
      theme: AppTheme.light,
      routerConfig: appRouter,
    );
  }
}

class ApiConfigurationErrorApp extends StatelessWidget {
  const ApiConfigurationErrorApp({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TOPICOS Ciudadano',
      theme: AppTheme.light,
      home: Scaffold(
        appBar: AppBar(title: const Text('Configuración requerida')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('$message\n\nEjecuta con --dart-define=API_BASE_URL=<URL_HTTPS_CONFIGURADA>.', textAlign: TextAlign.center),
            ),
          ),
        ),
      ),
    );
  }
}
