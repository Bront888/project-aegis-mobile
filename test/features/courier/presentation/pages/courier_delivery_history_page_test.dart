import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/courier/domain/entities/courier_delivery.dart';
import 'package:project_aegis_mobile/features/courier/domain/repositories/courier_deliveries_repository.dart';
import 'package:project_aegis_mobile/features/courier/presentation/pages/courier_delivery_history_page.dart';

class _FakeCourierDeliveriesRepository implements CourierDeliveriesRepository {
  _FakeCourierDeliveriesRepository(this.history);
  final List<CourierDelivery> history;
  bool shouldFail = false;

  @override
  Future<List<CourierDelivery>> getDeliveries() async => const [];

  @override
  Future<List<CourierDelivery>> getDeliveryHistory() async {
    if (shouldFail) throw Exception('history failed');
    return history;
  }

  @override
  Future<CourierDelivery> getDelivery(int orderId) async => history.first;

  @override
  Future<CourierDelivery> acceptDelivery(int orderId) async => history.first;

  @override
  Future<CourierDelivery> startDelivery(int orderId) async => history.first;

  @override
  Future<CourierDelivery> completeDelivery(int orderId) async => history.first;
}

void main() {
  const history = [
    CourierDelivery(
      id: 42,
      medicineName: 'Amoxicillin',
      quantity: 2,
      status: 'delivered',
      assignedToCurrentCourier: true,
    ),
    CourierDelivery(
      id: 41,
      medicineName: 'Paracetamol',
      quantity: 1,
      status: 'delivered',
      assignedToCurrentCourier: true,
    ),
  ];

  testWidgets('renders completed delivery history', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CourierDeliveryHistoryPage(
          repository: _FakeCourierDeliveriesRepository(history),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Delivery history'), findsOneWidget);
    expect(find.text('2 completed deliveries'), findsOneWidget);
    expect(find.text('Amoxicillin'), findsOneWidget);
    expect(find.text('Order #42 • Qty 2'), findsOneWidget);
    expect(find.text('Delivered'), findsNWidgets(2));
  });

  testWidgets('renders empty history state', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CourierDeliveryHistoryPage(
          repository: _FakeCourierDeliveriesRepository(const []),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No completed deliveries'), findsOneWidget);
  });

  testWidgets('renders history error state', (tester) async {
    final repository = _FakeCourierDeliveriesRepository(history)
      ..shouldFail = true;

    await tester.pumpWidget(
      MaterialApp(
        home: CourierDeliveryHistoryPage(repository: repository),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('We couldn’t load your history'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
