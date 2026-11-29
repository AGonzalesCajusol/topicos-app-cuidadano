import 'package:flutter/material.dart';

import '../../../shared/widgets/app_placeholder_page.dart';

class HistoryListPage extends StatelessWidget {
  const HistoryListPage({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AppPlaceholderPage(
      title: 'Historial',
      description: 'Consulta los servicios de recolección anteriores.',
      icon: Icons.history,
      actions: actions,
    );
  }
}
