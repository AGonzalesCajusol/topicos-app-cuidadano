import 'package:flutter/material.dart';

import '../../../shared/widgets/app_placeholder_page.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AppPlaceholderPage(
      title: 'Iniciar sesión',
      description: 'Accede a tu cuenta de ciudadano.',
      icon: Icons.login,
      actions: actions,
    );
  }
}
