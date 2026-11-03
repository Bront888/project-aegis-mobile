import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/state_views.dart';
import 'package:project_aegis_mobile/features/patient/domain/entities/patient_order.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_orders_repository.dart';
import 'package:project_aegis_mobile/features/patient/presentation/pages/patient_orders_page.dart';

PatientOrder _order(int id, String status, [String name = 'Paracetamol']) =>
    PatientOrder(id: id, medicineName: name, quantity: 1, status: status);

class _Orders implements PatientOrdersRepository {
  _Orders(this.script);

  final List<List<PatientOrder>?> script;
  int calls = 0;

  @override
  Future<List<PatientOrder>> getMyOrders() async {
    final step = script[calls < script.length ? calls : script.length - 1];
    calls++;
    if (step == null) throw Exception('offline');
    return step;
  }

  @override
  Future<PatientOrder> getOrder(int orderId) => throw UnimplementedError();
}

Future<void> _open(WidgetTester tester, _Orders repository) async {
  tester.view.physicalSize = const Size(900, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(home: PatientOrdersPage(repository: repository)),
  );
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  group('helpers', () {
    test('finished means delivered or declined only', () {
      expect(PatientOrdersPage.isFinished(_order(1, 'delivered')), isTrue);
      expect(PatientOrdersPage.isFinished(_order(1, 'rejected')), isTrue);
      expect(PatientOrdersPage.isFinished(_order(1, 'processing')), isFalse);
      expect(PatientOrdersPage.isFinished(_order(1, 'delivery_failed')), isFalse);
    });

    test('orders are listed newest first without changing the input', () {
      final input = [_order(1, 'pending'), _order(3, 'pending'), _order(2, 'pending')];
      expect(PatientOrdersPage.newestFirst(input).map((o) => o.id), [3, 2, 1]);
      expect(input.map((o) => o.id), [1, 3, 2]);
    });
  });

  testWidgets('splits orders into in progress and past', (tester) async {
    await _open(
      tester,
      _Orders([
        [
          _order(1, 'delivered', 'Ibuprofen'),
          _order(2, 'out_for_delivery', 'Amoxicillin'),
        ],
      ]),
    );

    expect(find.text('In progress'), findsOneWidget);
    expect(find.text('Past orders'), findsOneWidget);
    expect(find.text('Amoxicillin'), findsOneWidget);
    expect(find.text('Ibuprofen'), findsOneWidget);
    // In progress comes first.
    expect(
      tester.getTopLeft(find.text('Amoxicillin')).dy,
      lessThan(tester.getTopLeft(find.text('Ibuprofen')).dy),
    );
  });

  testWidgets('an empty history says so', (tester) async {
    await _open(tester, _Orders([const []]));

    expect(find.text('No orders yet'), findsOneWidget);
  });

  testWidgets('a failure is an error with retry, not an empty list',
      (tester) async {
    await _open(tester, _Orders([null]));

    expect(find.text('We couldn’t load your orders'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('No orders yet'), findsNothing);
  });

  testWidgets('a status change appears without refreshing', (tester) async {
    await _open(
      tester,
      _Orders([
        [_order(2, 'processing')],
        [_order(2, 'out_for_delivery')],
      ]),
    );
    expect(find.text('Processing'), findsOneWidget);

    await tester.pump(const Duration(seconds: 21));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Out for delivery'), findsOneWidget);
  });

  testWidgets('a failed refresh keeps the list and shows the banner',
      (tester) async {
    await _open(
      tester,
      _Orders([
        [_order(2, 'processing')],
        null,
      ]),
    );

    await tester.pump(const Duration(seconds: 21));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Paracetamol'), findsOneWidget);
    expect(find.byType(StaleBanner), findsOneWidget);
  });
}
