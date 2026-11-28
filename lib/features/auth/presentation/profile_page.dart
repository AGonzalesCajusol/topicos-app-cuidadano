import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/api_exception.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_error_state.dart';
import '../../../core/widgets/app_header.dart';
import '../../../core/widgets/app_loading.dart';
import '../models/citizen_profile_model.dart';
import '../services/citizen_auth_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({required this.authService, super.key});

  final CitizenAuthService authService;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<CitizenProfileModel> _profile;
  bool _isLoggingOut = false;

  @override
  void initState() {
    super.initState();
    _profile = widget.authService.getProfile();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: FutureBuilder<CitizenProfileModel>(
        future: _profile,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const AppLoading(message: 'Cargando perfil');
          if (snapshot.hasError) {
            final error = snapshot.error;
            return AppErrorState(message: error is ApiException ? error.message : 'Intenta nuevamente.', onRetry: () => setState(() => _profile = widget.authService.getProfile()));
          }
          final profile = snapshot.data;
          if (profile == null) return const AppErrorState(message: 'No se encontró el perfil.');
          return _ProfileContent(profile: profile, isLoggingOut: _isLoggingOut, onLogout: _logout);
        },
      ),
    );
  }

  Future<void> _logout() async {
    setState(() => _isLoggingOut = true);
    try {
      await widget.authService.logout();
      if (mounted) context.go('/auth/login');
    } on ApiException catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error.message)));
    } finally {
      if (mounted) setState(() => _isLoggingOut = false);
    }
  }
}

class _ProfileContent extends StatelessWidget {
  const _ProfileContent({required this.profile, required this.isLoggingOut, required this.onLogout});

  final CitizenProfileModel profile;
  final bool isLoggingOut;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppHeader(title: 'Hola, ${profile.firstName}', subtitle: 'Tu información ciudadana'),
              const SizedBox(height: AppSpacing.lg),
              AppCard(
                child: Column(
                  children: [
                    _ProfileRow(label: 'DNI', value: profile.dni),
                    _ProfileRow(label: 'Nombres', value: profile.firstName),
                    _ProfileRow(label: 'Apellidos', value: profile.lastName),
                    _ProfileRow(label: 'Correo', value: profile.email),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppButton.outlined(label: 'Cerrar sesión', onPressed: isLoggingOut ? null : onLogout, isLoading: isLoggingOut),
              const SizedBox(height: AppSpacing.sm),
              AppButton.secondary(label: 'Gestionar mi zona', onPressed: () => context.go('/zone'), icon: Icons.location_on_outlined),
              const SizedBox(height: AppSpacing.sm),
              AppButton.outlined(label: 'Ver programaciones', onPressed: () => context.go('/programming'), icon: Icons.calendar_month_outlined),
              const SizedBox(height: AppSpacing.sm),
              AppButton.outlined(label: 'Ver historial', onPressed: () => context.go('/history'), icon: Icons.history),
              const SizedBox(height: AppSpacing.sm),
              AppButton.outlined(label: 'Ver calificaciones', onPressed: () => context.go('/ratings'), icon: Icons.star_outline),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(children: [Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)), Expanded(flex: 2, child: Text(value, textAlign: TextAlign.right))]),
      );
}
