import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'package:topicos_ciudadano/core/theme/app_theme.dart';
import 'package:topicos_ciudadano/features/auth/presentation/widgets/auth_brand.dart';
import 'package:topicos_ciudadano/features/welcome/presentation/welcome_page.dart';
import 'package:topicos_ciudadano/features/welcome/presentation/widgets/welcome_illustration.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('welcome SVG asset is registered', () async {
    final svg = await rootBundle.loadString(WelcomeIllustration.assetPath);

    expect(svg, contains('<svg'));
    expect(svg, contains('</svg>'));
  });

  testWidgets('welcome displays compact brand and SVG', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const WelcomePage()),
    );

    await tester.pumpAndSettle();

    expect(find.byType(WelcomeIllustration), findsOneWidget);

    expect(find.byType(SvgPicture), findsOneWidget);

    expect(find.byIcon(LucideIcons.leaf), findsOneWidget);

    final brand = tester.widget<AuthBrand>(find.byType(AuthBrand));

    expect(brand.compact, isTrue);
    expect(tester.takeException(), isNull);
  });
}
