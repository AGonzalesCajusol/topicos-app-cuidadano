import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_design.dart';
import '../../auth/presentation/widgets/auth_brand.dart';
import 'widgets/welcome_illustration.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDesign.pagePadding,
                vertical: AppDesign.spaceLg,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: AppDesign.maxContentWidth,
                    minHeight: math.max(
                      0.0,
                      constraints.maxHeight - AppDesign.spaceLg * 2,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _WelcomeContent(),
                      Padding(
                        padding: const EdgeInsets.only(top: AppDesign.spaceXl),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (
                              var index = 0;
                              index < actions.length;
                              index++
                            ) ...[
                              if (index > 0) const SizedBox(height: 12),
                              actions[index],
                            ],
                            const SizedBox(height: 24),
                            const Text(
                              'TOPICOS Ciudadano V2',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: AppDesign.captionSize,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WelcomeContent extends StatelessWidget {
  const _WelcomeContent();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AuthBrand(compact: true),

        const SizedBox(height: AppDesign.spaceXl),

        const WelcomeIllustration(),

        const SizedBox(height: AppDesign.spaceXl),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFE1F0E5),
            borderRadius: BorderRadius.circular(AppDesign.radiusSm),
          ),
          child: const Text(
            'CONECTADOS POR TU CIUDAD',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
        ),

        const SizedBox(height: AppDesign.spaceMd),

        const Text(
          'Una ciudad más limpia',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: AppDesign.displaySize,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.5,
            height: 1.15,
          ),
        ),

        const SizedBox(height: AppDesign.spaceMd),

        const Text(
          'Consulta los servicios de recolección '
          'y conoce el recorrido en tu zona.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: AppDesign.bodySize,
            height: 1.7,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}
