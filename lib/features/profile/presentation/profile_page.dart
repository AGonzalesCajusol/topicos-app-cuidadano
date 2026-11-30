import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_design.dart';
import '../../../shared/widgets/app_placeholder_page.dart';

import '../../auth/data/models/citizen_model.dart';
import '../../auth/presentation/auth_scope.dart';
import '../../auth/presentation/widgets/session_logout_button.dart';

class SessionProfilePage extends StatelessWidget {
  const SessionProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.watch(context);

    return ProfilePage(
      citizen: auth.citizen,
      actions: [
        if (auth.citizen?.hasZone == true)
          OutlinedButton(
            onPressed: () =>
                Navigator.of(context).pushNamed(AppRoutes.zoneManage),
            child: const Text('Consultar o cambiar mi zona'),
          ),
        const SessionLogoutButton(),
      ],
    );
  }
}

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, this.citizen, this.actions = const []});

  final CitizenModel? citizen;
  final List<Widget> actions;

  String _initial(String value) {
    final name = value.trim();

    if (name.isEmpty) {
      return '';
    }

    return String.fromCharCode(name.runes.first).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final user = citizen;

    if (user == null) {
      return AppPlaceholderPage(
        title: 'Mi perfil',
        description: 'Consulta la información de tu cuenta.',
        icon: Icons.person_outline,
        actions: actions,
      );
    }

    final initials =
        '${_initial(user.firstName)}'
        '${_initial(user.lastName)}';

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDesign.pagePadding),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppDesign.maxContentWidth,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Mi perfil',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),

                const SizedBox(height: 6),

                const Text(
                  'Gestiona tu cuenta ciudadana.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: AppDesign.spaceLg),

                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, Color(0xFF15803D)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: Colors.white,
                        child: Text(
                          initials,
                          style: const TextStyle(
                            fontSize: 26,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),

                      const SizedBox(height: 16),

                      Text(
                        user.fullName,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                      const SizedBox(height: 6),

                      const Text(
                        'Cuenta ciudadana',
                        style: TextStyle(
                          color: Color(0xFFDCFCE7),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: AppDesign.spaceXl),

                const Text(
                  'Información personal',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: AppDesign.spaceMd),

                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        _ProfileInformation(
                          icon: LucideIcons.user,
                          label: 'Nombres y apellidos',
                          value: user.fullName,
                        ),

                        const Divider(height: 28),

                        _ProfileInformation(
                          icon: LucideIcons.creditCard,
                          label: 'Documento de identidad',
                          value: user.dni,
                        ),

                        const Divider(height: 28),

                        _ProfileInformation(
                          icon: LucideIcons.mail,
                          label: 'Correo electrónico',
                          value: user.email,
                        ),

                        const Divider(height: 28),

                        _ProfileInformation(
                          icon: LucideIcons.mapPin,
                          label: 'Zona de recolección',
                          value: user.hasZone
                              ? 'Zona asignada · ID ${user.zoneId}'
                              : 'Pendiente de asignación',
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: AppDesign.spaceXl),

                for (final action in actions) ...[
                  action,
                  const SizedBox(height: 16),
                ],

                const Text(
                  'TOPICOS Ciudadano V2',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProfileInformation extends StatelessWidget {
  const _ProfileInformation({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: const Color(0xFFE8F2EA),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),

        const SizedBox(width: 12),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                value,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
