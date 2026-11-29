import 'package:flutter/material.dart';

import '../../../shared/widgets/app_placeholder_page.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AppPlaceholderPage(
      title: 'Bienvenida',
      description: 'TOPICOS Ciudadano V2',
      icon: Icons.eco_outlined,
      actions: actions,
    );
  }
}
