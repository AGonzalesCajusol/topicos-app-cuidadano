import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

enum AppButtonVariant { primary, secondary, outlined }

class AppButton extends StatelessWidget {
  const AppButton({
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.isLoading = false,
    this.icon,
    this.expand = true,
    super.key,
  });

  const AppButton.primary({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.expand = true,
    super.key,
  }) : variant = AppButtonVariant.primary;

  const AppButton.secondary({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.expand = true,
    super.key,
  }) : variant = AppButtonVariant.secondary;

  const AppButton.outlined({
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.expand = true,
    super.key,
  }) : variant = AppButtonVariant.outlined;

  final String label;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final bool isLoading;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !isLoading;
    final child = isLoading
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          )
        : Text(label);
    final button = switch (variant) {
      AppButtonVariant.primary => ElevatedButton.icon(
          onPressed: enabled ? onPressed : null,
          icon: isLoading ? const SizedBox.shrink() : Icon(icon ?? Icons.arrow_forward),
          label: child,
        ),
      AppButtonVariant.secondary => FilledButton.icon(
          onPressed: enabled ? onPressed : null,
          icon: isLoading ? const SizedBox.shrink() : Icon(icon ?? Icons.check),
          label: child,
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.softGreen,
            foregroundColor: AppColors.darkGreen,
          ),
        ),
      AppButtonVariant.outlined => OutlinedButton.icon(
          onPressed: enabled ? onPressed : null,
          icon: isLoading ? const SizedBox.shrink() : Icon(icon ?? Icons.open_in_new),
          label: child,
        ),
    };
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}
