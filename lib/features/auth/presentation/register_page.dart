import 'package:flutter/material.dart';

import '../../../shared/widgets/app_placeholder_page.dart';

class RegisterPage extends StatelessWidget {
  const RegisterPage({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AppPlaceholderPage(
      title: 'Crear cuenta',
      description: 'Registra una nueva cuenta de ciudadano.',
      icon: Icons.person_add_alt_1,
      actions: actions,
    );
  }
}
