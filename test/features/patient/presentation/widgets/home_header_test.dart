import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/theme/app_theme.dart';
import 'package:project_aegis_mobile/features/patient/presentation/widgets/home_header.dart';
import 'package:project_aegis_mobile/features/shop/presentation/controllers/cart_controller.dart';

void main() {
  testWidgets('the greeting changes at noon while the screen stays open',
      (tester) async {
    var now = DateTime(2026, 11, 17, 11, 59, 30);
    final cart = CartController();
    addTearDown(cart.dispose);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          body: HomeHeader(
            cart: cart,
            onCart: () {},
            onNotifications: () {},
            onSearch: () {},
            name: 'Guest',
            subline: 'Browse freely. Sign up to order.',
            clock: () => now,
          ),
        ),
      ),
    );
    expect(find.text('Good morning, Guest'), findsOneWidget);

    now = DateTime(2026, 11, 17, 12, 0, 5);
    await tester.pump(const Duration(seconds: 40));
    expect(find.text('Good afternoon, Guest'), findsOneWidget);
  });
}
