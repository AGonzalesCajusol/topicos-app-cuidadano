import '../../features/auth/application/auth_controller.dart';

import 'app_routes.dart';

abstract final class AuthRoutePolicy {
  static const _guestRoutes = <String>{AppRoutes.login, AppRoutes.register};

  static const _routesRequiringZone = <String>{
    AppRoutes.main,
    AppRoutes.zoneManage,
    AppRoutes.programming,
    AppRoutes.programmingDetail,
    AppRoutes.tracking,
    AppRoutes.rating,
    AppRoutes.history,
    AppRoutes.historyDetail,
  };

  static bool canOpen(String route, AuthController auth) {
    // La ruta inicial resuelve el estado de sesion.
    if (route == AppRoutes.welcome) {
      return true;
    }

    if (_guestRoutes.contains(route)) {
      return auth.status == AuthStatus.unauthenticated && !auth.isAuthenticated;
    }

    if (route == AppRoutes.zone) {
      return auth.isAuthenticated && auth.needsZone;
    }

    if (_routesRequiringZone.contains(route)) {
      return auth.isAuthenticated && !auth.needsZone;
    }

    return false;
  }
}
