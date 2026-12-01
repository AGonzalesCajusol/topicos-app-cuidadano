import 'package:flutter/material.dart';

import '../../features/auth/presentation/auth_scope.dart';

import '../theme/app_colors.dart';

import 'auth_navigation.dart';
import 'auth_route_policy.dart';

class SessionRouteGuard extends StatefulWidget {
  const SessionRouteGuard({
    super.key,
    required this.routeName,
    required this.builder,
  });

  final String routeName;
  final WidgetBuilder builder;

  @override
  State<SessionRouteGuard> createState() => _SessionRouteGuardState();
}

class _SessionRouteGuardState extends State<SessionRouteGuard> {
  bool _redirectScheduled = false;

  void _scheduleRedirect() {
    if (_redirectScheduled) {
      return;
    }

    _redirectScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _redirectScheduled = false;

      if (!mounted) {
        return;
      }

      if (ModalRoute.of(context)?.isCurrent != true) {
        return;
      }

      final auth = AuthScope.read(context);

      if (AuthRoutePolicy.canOpen(widget.routeName, auth)) {
        return;
      }

      final destination = AuthNavigation.destinationFor(auth);

      if (destination == null || destination == widget.routeName) {
        return;
      }

      Navigator.of(context).pushNamedAndRemoveUntil(destination, (_) => false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.watch(context);

    final isCurrent = ModalRoute.of(context)?.isCurrent == true;

    if (AuthRoutePolicy.canOpen(widget.routeName, auth)) {
      return widget.builder(context);
    }

    if (isCurrent && AuthNavigation.destinationFor(auth) != null) {
      _scheduleRedirect();
    }

    return const Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                color: AppColors.primary,
                strokeWidth: 3,
              ),
              SizedBox(height: 20),
              Text(
                'Verificando acceso...',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
