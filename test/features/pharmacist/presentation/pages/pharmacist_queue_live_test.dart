import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/state_views.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/entities/pharmacist_order.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/repositories/pharmacist_orders_repository.dart';
import 'package:project_aegis_mobile/features/pharmacist/presentation/pages/pharmacist_orders_page.dart';

PharmacistOrder _order(int id, String status, [String name = 'Paracetamol']) =>
    PharmacistOrder(id: id, medicineName: name, quantity: 1, status: status);

class _Orders implements PharmacistOrdersRepository {
  _Orders(this.script);

  final List<List<PharmacistOrder>?> script;
  int calls = 0;

  @override
  Future<List<PharmacistOrder>> getOrders() async {
    final step = script[calls < script.length ? calls : script.length - 1];
    calls++;
    if (step == null) throw Exception('offline');
    return step;
  }

  @override
  Future<PharmacistOrder> getOrder(int orderId) => throw UnimplementedError();

  @override
  Future<PharmacistOrder> reviewOrder(int orderId, String status) =>
      throw UnimplementedError();
}

Future<void> _open(WidgetTester tester, _Orders repository) async {
  tester.view.physicalSize = const Size(900, 2800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(home: PharmacistOrdersPage(repository: repository)),
  );
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  group('QueueGroup', () {
    test('puts statuses where the pharmacy needs them', () {
      expect(QueueGroup.of('pending'), QueueGroup.needsYou);
      expect(QueueGroup.of('processing'), QueueGroup.needsYou);
      expect(QueueGroup.of('ready_for_delivery'), QueueGroup.onItsWay);
      expect(QueueGroup.of('out_for_delivery'), QueueGroup.onItsWay);
      expect(QueueGroup.of('delivery_failed'), QueueGroup.onItsWay);
      expect(QueueGroup.of('delivered'), QueueGroup.done);
      expect(QueueGroup.of('rejected'), QueueGroup.done);
    });

    test('an unknown status stays visible, never hidden', () {
      expect(QueueGroup.of('something_new'), QueueGroup.onItsWay);
    });
  });

  group('grouping', () {
    final orders = [
      _order(5, 'pending'),
      _order(2, 'processing'),
      _order(9, 'delivered'),
      _order(7, 'ready_for_delivery'),
      _order(8, 'out_for_delivery'),
      _order(3, 'rejected'),
    ];

    test('every order lands in exactly one group', () {
      final groups = PharmacistOrdersPage.group(orders);
      final total = groups.values.fold<int>(0, (n, list) => n + list.length);
      expect(total, orders.length);
    });

    test('the longest-waiting order is first in Needs you', () {
      final groups = PharmacistOrdersPage.group(orders);
      expect(groups[QueueGroup.needsYou]!.map((o) => o.id), [2, 5]);
    });

    test('the other groups show the newest first', () {
      final groups = PharmacistOrdersPage.group(orders);
      expect(groups[QueueGroup.onItsWay]!.map((o) => o.id), [8, 7]);
      expect(groups[QueueGroup.done]!.map((o) => o.id), [9, 3]);
    });
  });

  group('newPending', () {
    test('finds pending orders that were not there before', () {
      expect(
        PharmacistOrdersPage.newPending(
          [_order(1, 'pending')],
          [_order(1, 'pending'), _order(2, 'pending'), _order(3, 'processing')],
        ),
        {2},
      );
    });

    test('an order that only changed status is not new', () {
      expect(
        PharmacistOrdersPage.newPending(
          [_order(1, 'processing')],
          [_order(1, 'pending')],
        ),
        isEmpty,
      );
    });
  });

  testWidgets('shows the groups with what needs the pharmacy first',
      (tester) async {
    await _open(
      tester,
      _Orders([
        [
          _order(9, 'delivered', 'Ibuprofen'),
          _order(8, 'out_for_delivery', 'Vitamin C'),
          _order(1, 'pending', 'Amoxicillin'),
        ],
      ]),
    );

    expect(find.text('Needs you'), findsOneWidget);
    expect(find.text('With the courier'), findsOneWidget);
    expect(find.text('Finished'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Amoxicillin')).dy,
      lessThan(tester.getTopLeft(find.text('Vitamin C')).dy),
    );
    expect(
      tester.getTopLeft(find.text('Vitamin C')).dy,
      lessThan(tester.getTopLeft(find.text('Ibuprofen')).dy),
    );
  });

  testWidgets('a failure is an error with retry, not an empty queue',
      (tester) async {
    await _open(tester, _Orders([null]));

    expect(find.text('We couldn’t load your orders'), findsOneWidget);
    expect(find.text('No orders yet'), findsNothing);
  });

  testWidgets('a new pending order appears and gives a haptic tap',
      (tester) async {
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

    await _open(
      tester,
      _Orders([
        [_order(1, 'pending', 'Amoxicillin')],
        [_order(1, 'pending', 'Amoxicillin'), _order(2, 'pending', 'Zinc')],
      ]),
    );
    expect(find.text('Zinc'), findsNothing);
    expect(haptics, isEmpty);

    await tester.pump(const Duration(seconds: 11));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Zinc'), findsOneWidget);
    expect(haptics, isNotEmpty);
  });

  testWidgets('a failed refresh keeps the queue and shows the banner',
      (tester) async {
    await _open(
      tester,
      _Orders([
        [_order(1, 'pending', 'Amoxicillin')],
        null,
      ]),
    );

    await tester.pump(const Duration(seconds: 11));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Amoxicillin'), findsOneWidget);
    expect(find.byType(StaleBanner), findsOneWidget);
  });
}
