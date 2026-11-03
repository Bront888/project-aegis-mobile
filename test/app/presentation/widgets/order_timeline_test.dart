import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/order_timeline.dart';

void main() {
  group('OrderTimeline.currentStep', () {
    test('maps every status to its step', () {
      expect(OrderTimeline.currentStep('pending'), 0);
      expect(OrderTimeline.currentStep('processing'), 1);
      expect(OrderTimeline.currentStep('ready_for_delivery'), 2);
      expect(OrderTimeline.currentStep('out_for_delivery'), 3);
      expect(OrderTimeline.currentStep('delivered'), 4);
      expect(OrderTimeline.currentStep('delivery_failed'), 3);
    });

    test('declined and unknown statuses have no steps', () {
      expect(OrderTimeline.currentStep('rejected'), isNull);
      expect(OrderTimeline.currentStep('something_new'), isNull);
      expect(OrderTimeline.currentStep(''), isNull);
    });
  });

  group('OrderTimeline widget', () {
    Widget host(String status) =>
        MaterialApp(home: Scaffold(body: OrderTimeline(status: status)));

    testWidgets('shows all five steps for an order in progress', (tester) async {
      await tester.pumpWidget(host('processing'));

      for (final step in OrderTimeline.steps) {
        expect(find.text(step), findsOneWidget);
      }
      // Done, current and upcoming are announced to screen readers.
      expect(find.bySemanticsLabel('Received, done'), findsOneWidget);
      expect(find.bySemanticsLabel('Preparing, in progress'), findsOneWidget);
      expect(find.bySemanticsLabel('On the way, to come'), findsOneWidget);
    });

    testWidgets('a delivered order has every step done', (tester) async {
      await tester.pumpWidget(host('delivered'));

      expect(find.bySemanticsLabel('Delivered to you, done'), findsOneWidget);
      expect(find.bySemanticsLabel('On the way, done'), findsOneWidget);
    });

    testWidgets('a failed delivery marks the last step as not completed',
        (tester) async {
      await tester.pumpWidget(host('delivery_failed'));

      expect(find.bySemanticsLabel('On the way, done'), findsOneWidget);
      expect(
        find.bySemanticsLabel('Delivered to you, not completed'),
        findsOneWidget,
      );
    });

    testWidgets('a declined order shows nothing', (tester) async {
      await tester.pumpWidget(host('rejected'));

      expect(find.text('Received'), findsNothing);
    });
  });
}
