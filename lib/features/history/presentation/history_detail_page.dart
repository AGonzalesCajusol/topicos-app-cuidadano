import 'package:flutter/material.dart';

import '../../../shared/widgets/app_placeholder_page.dart';

class HistoryDetailPage extends StatelessWidget {
  const HistoryDetailPage({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AppPlaceholderPage(
      title: 'Detalle del recorrido',
      description: 'Consulta la información del servicio realizado.',
      icon: Icons.receipt_long_outlined,
      actions: actions,
    );
  }
}
