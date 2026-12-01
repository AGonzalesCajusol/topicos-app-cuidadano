import 'package:flutter/material.dart';

import '../../../shared/widgets/app_placeholder_page.dart';

class ProgrammingDetailPage extends StatelessWidget {
  const ProgrammingDetailPage({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AppPlaceholderPage(
      title: 'Detalle de programación',
      description: 'Consulta la información del servicio programado.',
      icon: Icons.event_note,
      actions: actions,
    );
  }
}
