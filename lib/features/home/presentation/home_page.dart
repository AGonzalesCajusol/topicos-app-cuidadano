import 'package:flutter/material.dart';

import '../../../shared/widgets/app_placeholder_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AppPlaceholderPage(
      title: 'Inicio',
      description: 'Consulta los servicios de recolección de tu zona.',
      icon: Icons.home_outlined,
      actions: actions,
    );
  }
}
