import 'package:flutter/material.dart';

import '../../features/auth/application/auth_controller.dart';
import 'app_routes.dart';

abstract final class AuthNavigation {
  static String? destinationFor(AuthController auth) {
    if (auth.isBusy || auth.status == AuthStatus.initial) {
      return null;
    }

    if (!auth.isAuthenticated) {
      return AppRoutes.welcome;
    }

    return auth.needsZone ? AppRoutes.zone : AppRoutes.main;
  }

  static void finishSignIn(BuildContext context, AuthController auth) {
    if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }

    if (!auth.isAuthenticated && auth.status != AuthStatus.error) {
      return;
    }

    final destination = destinationFor(auth);

    if (destination == null) {
      return;
    }

    Navigator.of(context).pushNamedAndRemoveUntil(destination, (_) => false);
  }
}
