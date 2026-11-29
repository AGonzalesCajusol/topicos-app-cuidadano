import 'package:flutter/material.dart';

import '../../../shared/widgets/app_placeholder_page.dart';

class TrackingPage extends StatelessWidget {
  const TrackingPage({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AppPlaceholderPage(
      title: 'Seguimiento del recorrido',
      description: 'Consulta el recorrido del vehículo recolector.',
      icon: Icons.map_outlined,
      actions: actions,
    );
  }
}
