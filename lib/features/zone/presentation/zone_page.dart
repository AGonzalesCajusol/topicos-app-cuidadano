import 'package:flutter/material.dart';

import '../../../shared/widgets/app_placeholder_page.dart';

class ZonePage extends StatelessWidget {
  const ZonePage({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AppPlaceholderPage(
      title: 'Mi zona',
      description: 'Identifica y confirma tu zona de residencia.',
      icon: Icons.location_on_outlined,
      actions: actions,
    );
  }
}
