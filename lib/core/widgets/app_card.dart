import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

class AppCard extends StatelessWidget {
  const AppCard({required this.child, this.padding, this.onTap, super.key});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding ?? const EdgeInsets.all(AppSpacing.md), child: child);
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: AppElevation.none,
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}
