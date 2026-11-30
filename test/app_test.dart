import 'support/test_dependencies.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:topicos_ciudadano/main.dart';
import 'package:topicos_ciudadano/core/theme/app_colors.dart';

void main() {
  testWidgets('Citizen app starts with the global theme', (tester) async {
    await tester.pumpWidget(
      TopicosCiudadanoApp(createDependencies: createTestDependencies),
    );
    await tester.pumpAndSettle();

    expect(find.text('TOPICOS Ciudadano V2'), findsOneWidget);

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));

    expect(app.theme!.useMaterial3, isTrue);
    expect(app.theme!.colorScheme.primary, AppColors.primary);
    expect(app.theme!.scaffoldBackgroundColor, AppColors.background);
  });
}
