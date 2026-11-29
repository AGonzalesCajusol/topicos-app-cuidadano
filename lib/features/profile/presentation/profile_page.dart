import 'package:flutter/material.dart';

import '../../../shared/widgets/app_placeholder_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AppPlaceholderPage(
      title: 'Mi perfil',
      description: 'Consulta la información de tu cuenta.',
      icon: Icons.person_outline,
      actions: actions,
    );
  }
}
