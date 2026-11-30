import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/theme/app_design.dart';

class WelcomeIllustration extends StatelessWidget {
  const WelcomeIllustration({super.key});

  static const assetPath = 'assets/illustrations/sustainable_city.svg';

  @override
  Widget build(BuildContext context) {
    final illustration = SvgPicture.asset(
      assetPath,
      width: double.infinity,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );

    final content = AspectRatio(aspectRatio: 400 / 280, child: illustration);

    if (MediaQuery.disableAnimationsOf(context)) {
      return content;
    }

    return content
        .animate()
        .fadeIn(duration: AppDesign.animationSlow, curve: Curves.easeOut)
        .slideY(
          begin: 0.04,
          end: 0,
          duration: AppDesign.animationSlow,
          curve: Curves.easeOutCubic,
        );
  }
}
