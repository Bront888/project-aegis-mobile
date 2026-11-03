import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/osbront_bottom_nav.dart';

const _items = [
  OsbrontNavItem(
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
    label: 'Home',
  ),
  OsbrontNavItem(icon: Icons.receipt_long_outlined, label: 'Orders'),
  OsbrontNavItem(icon: Icons.person_outline, label: 'Profile'),
];

Widget _host({
  List<OsbrontNavItem> items = _items,
  int index = 0,
  ValueChanged<int>? onSelected,
  bool reduceMotion = false,
}) =>
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Scaffold(
          bottomNavigationBar: OsbrontBottomNav(
            items: items,
            currentIndex: index,
            onSelected: onSelected ?? (_) {},
          ),
        ),
      ),
    );

void main() {
  testWidgets('shows every label', (tester) async {
    await tester.pumpWidget(_host());

    for (final label in ['Home', 'Orders', 'Profile']) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('the selected item shows its filled icon, the others do not',
      (tester) async {
    await tester.pumpWidget(_host());

    expect(find.byIcon(Icons.home_rounded), findsOneWidget);
    expect(find.byIcon(Icons.home_outlined), findsNothing);
    expect(find.byIcon(Icons.receipt_long_outlined), findsOneWidget);
  });

  testWidgets('the glass uses a real blur', (tester) async {
    await tester.pumpWidget(_host());

    expect(find.byType(BackdropFilter), findsOneWidget);
  });

  testWidgets('calls onSelected when another item is tapped', (tester) async {
    int? picked;
    await tester.pumpWidget(_host(onSelected: (i) => picked = i));

    await tester.tap(find.text('Orders'));
    expect(picked, 1);
  });

  testWidgets('tapping the selected item does nothing', (tester) async {
    var calls = 0;
    await tester.pumpWidget(_host(onSelected: (_) => calls++));

    await tester.tap(find.text('Home'));
    expect(calls, 0);
  });

  testWidgets('switching gives a haptic tick', (tester) async {
    final haptics = <MethodCall>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') haptics.add(call);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );

    await tester.pumpWidget(_host(onSelected: (_) {}));
    await tester.tap(find.text('Profile'));

    expect(haptics, hasLength(1));
  });

  testWidgets('the highlight slides to the selected item', (tester) async {
    await tester.pumpWidget(_host(index: 0));
    final before = tester.widget<AnimatedPositioned>(find.byType(AnimatedPositioned));
    expect(before.left, 0);

    await tester.pumpWidget(_host(index: 2));
    await tester.pump(const Duration(milliseconds: 400));

    final after = tester.widget<AnimatedPositioned>(find.byType(AnimatedPositioned));
    expect(after.left, after.width! * 2);
    expect(after.duration, OsbrontBottomNav.slide);
  });

  testWidgets('reduce motion makes the highlight jump', (tester) async {
    await tester.pumpWidget(_host(reduceMotion: true));

    final lens = tester.widget<AnimatedPositioned>(find.byType(AnimatedPositioned));
    expect(lens.duration, Duration.zero);
  });

  group('badge', () {
    OsbrontNavItem orders(int? badge) => OsbrontNavItem(
          icon: Icons.receipt_long_outlined,
          label: 'Orders',
          badge: badge,
        );

    testWidgets('shows the count and announces it', (tester) async {
      await tester.pumpWidget(_host(items: [_items[0], orders(3), _items[2]]));

      expect(find.text('3'), findsOneWidget);
      expect(find.bySemanticsLabel('Orders, 3 waiting'), findsOneWidget);
    });

    testWidgets('large counts are capped', (tester) async {
      await tester.pumpWidget(_host(items: [_items[0], orders(250), _items[2]]));

      expect(find.text('99+'), findsOneWidget);
    });

    testWidgets('zero or no count shows no bubble', (tester) async {
      await tester.pumpWidget(_host(items: [_items[0], orders(0), _items[2]]));
      expect(find.text('0'), findsNothing);

      await tester.pumpWidget(_host(items: [_items[0], orders(null), _items[2]]));
      expect(find.bySemanticsLabel('Orders'), findsOneWidget);
    });
  });

  testWidgets('pages inside the shell do not draw their own bar',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AuthenticatedShellScope(
          child: Scaffold(
            bottomNavigationBar: OsbrontBottomNav(
              items: _items,
              currentIndex: 0,
              onSelected: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Home'), findsNothing);
  });
}
