import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:project_aegis_mobile/app/presentation/widgets/count_up_text.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/mini_bar_chart.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/state_views.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/status_chip.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/skeleton.dart';

Widget _host(Widget child) => MaterialApp(home: Scaffold(body: child));

void main() {
  testWidgets('ErrorState offers retry and is not an empty list', (tester) async {
    var retried = 0;
    await tester.pumpWidget(_host(ErrorState(onRetry: () => retried++)));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Try again'), findsOneWidget);
    await tester.tap(find.text('Try again'));
    expect(retried, 1);
  });

  testWidgets('EmptyState shows title, message and action', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      _host(
        EmptyState(
          icon: Icons.local_shipping_outlined,
          title: 'No deliveries yet',
          message: 'New jobs appear here.',
          actionLabel: 'Refresh',
          onAction: () => tapped = true,
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('No deliveries yet'), findsOneWidget);
    expect(find.text('New jobs appear here.'), findsOneWidget);
    await tester.tap(find.text('Refresh'));
    expect(tapped, isTrue);
  });

  testWidgets('wake hint appears only after the delay', (tester) async {
    await tester.pumpWidget(
      _host(const SkeletonWithWakeHint(child: SkeletonList(itemCount: 2))),
    );

    AnimatedOpacity hint() => tester.widget<AnimatedOpacity>(
          find.ancestor(
            of: find.textContaining('Waking things up'),
            matching: find.byType(AnimatedOpacity),
          ),
        );

    expect(hint().opacity, 0);
    await tester.pump(const Duration(seconds: 7));
    expect(hint().opacity, 1);
  });

  testWidgets('CountUpText counts up to the final value', (tester) async {
    await tester.pumpWidget(_host(const CountUpText(value: 120)));
    expect(find.text('0'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('120'), findsOneWidget);
  });

  testWidgets('CountUpText formats with the given formatter', (tester) async {
    await tester.pumpWidget(
      _host(CountUpText(value: 5, format: (v) => '$v items')),
    );
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('5 items'), findsOneWidget);
  });

  testWidgets('MiniBarChart shows one label per bar and handles zeros',
      (tester) async {
    await tester.pumpWidget(
      _host(
        const MiniBarChart(
          data: [
            BarDatum(label: 'M', value: 0),
            BarDatum(label: 'T', value: 3),
            BarDatum(label: 'W', value: 0),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('M'), findsOneWidget);
    expect(find.text('T'), findsOneWidget);
    expect(find.text('W'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('status labels cover every backend status', () {
    expect(OrderStatusChip.labelFor('pending'), 'Pending');
    expect(OrderStatusChip.labelFor('ready_for_delivery'), 'Ready for delivery');
    expect(OrderStatusChip.labelFor('out_for_delivery'), 'Out for delivery');
    expect(OrderStatusChip.labelFor('delivered'), 'Delivered');
    expect(OrderStatusChip.labelFor('delivery_failed'), 'Delivery failed');
    expect(OrderStatusChip.labelFor('rejected'), 'Rejected');
    expect(OrderStatusChip.labelFor('something_new'), 'Something new');
  });

  testWidgets('OrderStatusChip renders its label', (tester) async {
    await tester.pumpWidget(
      _host(const OrderStatusChip(status: 'out_for_delivery')),
    );
    expect(find.text('Out for delivery'), findsOneWidget);
  });
}
