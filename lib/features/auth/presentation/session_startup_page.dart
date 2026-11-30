import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/navigation/auth_navigation.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_design.dart';
import '../../../shared/widgets/app_button.dart';

import '../application/auth_controller.dart';
import 'auth_scope.dart';
import 'widgets/auth_brand.dart';

class SessionStartupPage extends StatefulWidget {
  const SessionStartupPage({super.key, required this.welcomeBuilder});

  final WidgetBuilder welcomeBuilder;

  @override
  State<SessionStartupPage> createState() => _SessionStartupPageState();
}

class _SessionStartupPageState extends State<SessionStartupPage> {
  bool _navigationScheduled = false;

  void _scheduleNavigation() {
    if (_navigationScheduled) {
      return;
    }

    _navigationScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigationScheduled = false;

      if (!mounted) {
        return;
      }

      if (ModalRoute.of(context)?.isCurrent != true) {
        return;
      }

      final auth = AuthScope.read(context);

      if (!auth.isAuthenticated || auth.isBusy) {
        return;
      }

      AuthNavigation.finishSignIn(context, auth);
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.watch(context);

    if (auth.status == AuthStatus.unauthenticated) {
      return widget.welcomeBuilder(context);
    }

    if (auth.status == AuthStatus.error && !auth.isBusy) {
      return _StartupView(
        errorMessage: auth.errorMessage ?? 'No se pudo recuperar tu sesión.',
        onRetry: () {
          auth.restoreSession();
        },
      );
    }

    if (auth.isAuthenticated && !auth.isBusy) {
      if (ModalRoute.of(context)?.isCurrent == true) {
        _scheduleNavigation();
      }
    }

    return const _StartupView();
  }
}

class _StartupView extends StatelessWidget {
  const _StartupView({this.errorMessage, this.onRetry});

  final String? errorMessage;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final hasError = errorMessage != null;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppDesign.pagePadding),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AuthBrand(compact: true),

                  const SizedBox(height: AppDesign.space2xl),

                  if (hasError) ...[
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE1F0E5),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Icon(
                        LucideIcons.circleAlert,
                        color: AppColors.primary,
                        size: 30,
                      ),
                    ),

                    const SizedBox(height: AppDesign.spaceLg),

                    const Text(
                      'No pudimos verificar tu sesión',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),

                    const SizedBox(height: AppDesign.spaceMd),

                    Text(
                      errorMessage!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: AppDesign.bodySize,
                        height: 1.6,
                      ),
                    ),

                    const SizedBox(height: AppDesign.spaceXl),

                    AppButton(label: 'Reintentar', onPressed: onRetry),
                  ] else ...[
                    const SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: AppColors.primary,
                        semanticsLabel: 'Verificando sesión',
                      ),
                    ),

                    const SizedBox(height: AppDesign.spaceLg),

                    const Text(
                      'Preparando tu sesión',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 8),

                    const Text(
                      'Estamos verificando tu acceso.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
