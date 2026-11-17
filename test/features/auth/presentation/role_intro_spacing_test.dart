import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/theme/app_theme.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/authenticated_user.dart';
import 'package:project_aegis_mobile/features/auth/presentation/pages/role_intro_page.dart';

void main() {
  // Regression: with the Android navigation bar showing, Create account sat
  // directly on the bar instead of keeping its gap above it.
  for (final role in UserRole.values.where((r) => r != UserRole.admin)) {
    testWidgets('${role.name}: Create account clears the navigation bar',
        (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.5;
      tester.view.padding = const FakeViewPadding(bottom: 120);
      tester.view.viewPadding = const FakeViewPadding(bottom: 120);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light(), home: RoleIntroPage(role: role)),
      );
      await tester.pump();

      final screenHeight = 2400 / 2.5;
      const navBar = 120 / 2.5;
      final button = tester.getRect(
        find.widgetWithText(OutlinedButton, 'Create account'),
      );
      expect(button.bottom, lessThanOrEqualTo(screenHeight - navBar - 28));
    });
  }
}
