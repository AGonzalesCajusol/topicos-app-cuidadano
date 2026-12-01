import 'package:flutter/material.dart';

import '../../../shared/widgets/app_placeholder_page.dart';

class ProgrammingListPage extends StatelessWidget {
  const ProgrammingListPage({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AppPlaceholderPage(
      title: 'Mis programaciones',
      description: 'Consulta las próximas programaciones.',
      icon: Icons.calendar_today_outlined,
      actions: actions,
    );
  }
}
