import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../../core/theme/app_colors.dart';

class AuthBrand extends StatelessWidget {
  const AuthBrand({
    super.key,
    this.onDarkBackground = false,
    this.compact = false,
  });

  final bool onDarkBackground;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final foreground = onDarkBackground ? Colors.white : AppColors.primary;

    final mark = Container(
      width: compact ? 48 : 76,
      height: compact ? 48 : 76,
      decoration: BoxDecoration(
        color: onDarkBackground ? const Color(0x33FFFFFF) : AppColors.primary,
        borderRadius: BorderRadius.circular(compact ? 16 : 24),
      ),
      child: Icon(
        compact ? LucideIcons.leaf : Icons.local_shipping_outlined,
        size: compact ? 27 : 42,
        color: Colors.white,
      ),
    );

    final wordmark = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: compact
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Text(
          'TOPICOS',
          style: TextStyle(
            color: foreground,
            fontSize: compact ? 21 : 30,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'CIUDADANO',
          style: TextStyle(
            color: foreground,
            fontSize: compact ? 10 : 13,
            fontWeight: FontWeight.w600,
            letterSpacing: compact ? 2.6 : 4,
          ),
        ),
      ],
    );

    if (compact) {
      return Row(
        children: [
          mark,
          const SizedBox(width: 12),
          Flexible(child: wordmark),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [mark, const SizedBox(height: 16), wordmark],
    );
  }
}
