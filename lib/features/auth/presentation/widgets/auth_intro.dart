import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_design.dart';
import 'auth_brand.dart';

class AuthIntro extends StatelessWidget {
  const AuthIntro({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.description,
    this.compact = false,
  });

  final String eyebrow;
  final String title;
  final String description;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AuthBrand(compact: true),

        SizedBox(height: compact ? AppDesign.spaceLg : AppDesign.space2xl),

        Text(
          eyebrow,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
          ),
        ),

        const SizedBox(height: AppDesign.spaceMd),

        Text(
          title,
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: compact ? 30 : 36,
            fontWeight: FontWeight.w800,
            height: 1.15,
            letterSpacing: -1.3,
          ),
        ),

        const SizedBox(height: AppDesign.spaceMd),

        Text(
          description,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: AppDesign.bodySize,
            height: 1.6,
          ),
        ),
      ],
    );

    if (MediaQuery.disableAnimationsOf(context)) {
      return content;
    }

    return content
        .animate()
        .fadeIn(duration: AppDesign.animationSlow, curve: Curves.easeOut)
        .slideY(
          begin: 0.025,
          end: 0,
          duration: AppDesign.animationSlow,
          curve: Curves.easeOutCubic,
        );
  }
}
