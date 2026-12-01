import 'dart:async';

import 'package:flutter/material.dart';

import 'app/app_dependencies.dart';
import 'core/theme/app_theme.dart';
import 'core/navigation/app_router.dart';
import 'core/navigation/session_route_guard.dart';

import 'features/auth/presentation/auth_scope.dart';
import 'features/auth/presentation/session_startup_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const TopicosCiudadanoApp());
}

class TopicosCiudadanoApp extends StatefulWidget {
  const TopicosCiudadanoApp({super.key, this.createDependencies});

  final AppDependencies Function()? createDependencies;

  @override
  State<TopicosCiudadanoApp> createState() => _TopicosCiudadanoAppState();
}

class _TopicosCiudadanoAppState extends State<TopicosCiudadanoApp> {
  late final AppDependencies _dependencies;

  @override
  void initState() {
    super.initState();

    _dependencies = (widget.createDependencies ?? AppDependencies.production)();

    unawaited(_dependencies.auth.restoreSession());
  }

  @override
  void dispose() {
    _dependencies.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final routes = AppRouter.buildRoutes(
      createZoneController: _dependencies.createZoneController,
      createProgrammingController: _dependencies.programmingRepository == null
          ? null
          : () => _dependencies.createProgrammingController()!,
      createProgrammingDetailController:
          _dependencies.programmingRepository == null
          ? null
          : (id) => _dependencies.createProgrammingDetailController(id)!,
      createTrackingController: _dependencies.programmingRepository == null
          ? null
          : (id) => _dependencies.createTrackingController(id)!,
      trackingLocationService: _dependencies.locationService,
      createRatingController: _dependencies.programmingRepository == null
          ? null
          : (id) => _dependencies.createRatingController(id)!,
      createHistoryController: _dependencies.programmingRepository == null
          ? null
          : (id) => _dependencies.createHistoryController(id)!,
      showMapTiles: _dependencies.useMapTiles,
    );

    final welcomeBuilder = routes[AppRoutes.welcome]!;

    return AuthScope(
      controller: _dependencies.auth,
      child: MaterialApp(
        title: 'TOPICOS Ciudadano',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        initialRoute: AppRoutes.welcome,
        routes: {
          for (final entry in routes.entries)
            if (entry.key != AppRoutes.welcome)
              entry.key: (context) =>
                  SessionRouteGuard(routeName: entry.key, builder: entry.value),
          AppRoutes.welcome: (context) =>
              SessionStartupPage(welcomeBuilder: welcomeBuilder),
        },
      ),
    );
  }
}
