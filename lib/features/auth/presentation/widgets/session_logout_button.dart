import 'package:flutter/material.dart';

import '../../../../core/navigation/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_design.dart';

import '../auth_scope.dart';
import 'auth_error_banner.dart';

class SessionLogoutButton extends StatefulWidget {
  const SessionLogoutButton({super.key});

  @override
  State<SessionLogoutButton> createState() => _SessionLogoutButtonState();
}

class _SessionLogoutButtonState extends State<SessionLogoutButton> {
  bool _confirming = false;
  bool _attempted = false;

  Future<void> _logout() async {
    final auth = AuthScope.read(context);

    if (_confirming || auth.isBusy || !auth.isAuthenticated) {
      return;
    }

    _confirming = true;

    bool? confirmed;

    try {
      confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('¿Cerrar sesión?'),
          content: const Text(
            'Tu cuenta seguirá disponible. '
            'Podrás ingresar nuevamente con tu correo '
            'y contraseña.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Sí, cerrar sesión'),
            ),
          ],
        ),
      );
    } finally {
      _confirming = false;
    }

    if (!mounted || confirmed != true || auth.isBusy || !auth.isAuthenticated) {
      return;
    }

    setState(() {
      _attempted = true;
    });

    await auth.logout();

    if (!mounted) {
      return;
    }

    if (!auth.isAuthenticated) {
      Navigator.of(context)
          .pushNamedAndRemoveUntil(AppRoutes.welcome, (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.watch(context);

    final error = _attempted ? auth.errorMessage : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (error != null && auth.isAuthenticated) ...[
          AuthErrorBanner(message: error, onDismiss: auth.clearError),
          const SizedBox(height: AppDesign.spaceMd),
        ],

        OutlinedButton(
          onPressed: auth.isBusy || !auth.isAuthenticated ? null : _logout,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.error,
            side: const BorderSide(color: AppColors.error),
            minimumSize: const Size(0, AppDesign.buttonHeight),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: auth.isBusy
              ? const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.error,
                      ),
                    ),
                    SizedBox(width: 12),
                    Text('Cerrando sesión'),
                  ],
                )
              : const Text('Cerrar sesión'),
        ),
      ],
    );
  }
}
