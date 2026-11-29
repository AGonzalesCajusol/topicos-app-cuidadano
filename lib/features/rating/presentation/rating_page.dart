import 'package:flutter/material.dart';

import '../../../shared/widgets/app_placeholder_page.dart';

class RatingPage extends StatelessWidget {
  const RatingPage({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return AppPlaceholderPage(
      title: 'Calificar servicio',
      description: 'Comparte tu valoración del servicio recibido.',
      icon: Icons.star_outline,
      actions: actions,
    );
  }
}
