import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/osbront_bottom_nav.dart';

void main() {
  testWidgets('renders the selected item as an elevated white icon', (
    tester,
  ) async {
    var selectedIndex = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: OsbrontBottomNav(
            items: const [
              OsbrontNavItem(icon: Icons.home_outlined, label: 'Home'),
              OsbrontNavItem(
                icon: Icons.receipt_long_outlined,
                label: 'Orders',
              ),
            ],
            currentIndex: selectedIndex,
            onSelected: (index) => selectedIndex = index,
          ),
        ),
      ),
    );

    final selectedIcon = find.byIcon(Icons.home_outlined);
    expect(selectedIcon, findsOneWidget);

    final selectedContainer = find.byWidgetPredicate(
      (widget) =>
          widget is AnimatedContainer &&
          widget.decoration is BoxDecoration &&
          (widget.decoration as BoxDecoration).color == Colors.white,
    );

    expect(selectedContainer, findsOneWidget);
  });

  testWidgets('calls onSelected when an inactive item is tapped', (
    tester,
  ) async {
    var selectedIndex = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: OsbrontBottomNav(
            items: const [
              OsbrontNavItem(icon: Icons.home_outlined, label: 'Home'),
              OsbrontNavItem(
                icon: Icons.receipt_long_outlined,
                label: 'Orders',
              ),
            ],
            currentIndex: selectedIndex,
            onSelected: (index) => selectedIndex = index,
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.receipt_long_outlined));
    expect(selectedIndex, 1);
  });
}
