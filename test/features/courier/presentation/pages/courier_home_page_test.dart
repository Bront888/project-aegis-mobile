import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/courier/domain/entities/courier_delivery.dart';
import 'package:project_aegis_mobile/features/courier/domain/repositories/courier_deliveries_repository.dart';
import 'package:project_aegis_mobile/features/courier/presentation/pages/courier_home_page.dart';

class _FakeCourierDeliveriesRepository implements CourierDeliveriesRepository {
  _FakeCourierDeliveriesRepository(this.deliveries);
  final List<CourierDelivery> deliveries;
  bool shouldFail = false;

  @override
  Future<List<CourierDelivery>> getDeliveries() async {
    if (shouldFail) throw Exception('Unable to load deliveries');
    return deliveries;
  }

  @override
  Future<List<CourierDelivery>> getDeliveryHistory() async => const [];

  @override
  Future<CourierDelivery> getDelivery(int orderId) async => deliveries.firstWhere((delivery) => delivery.id == orderId);
  @override
  Future<CourierDelivery> acceptDelivery(int orderId) async =>
      deliveries.firstWhere((delivery) => delivery.id == orderId);

  @override
  Future<CourierDelivery> startDelivery(int orderId) async =>
      deliveries.firstWhere((delivery) => delivery.id == orderId);
  @override
  Future<CourierDelivery> completeDelivery(int orderId) async =>
      throw UnimplementedError('completeDelivery is not used by this test');
}

void main() {
  const deliveries = [
    CourierDelivery(id: 1, medicineName: 'Amoxicillin', quantity: 2, status: 'ready_for_delivery'),
    CourierDelivery(id: 2, medicineName: 'Paracetamol', quantity: 1, status: 'out_for_delivery'),
  ];

  testWidgets('renders courier workspace and delivery metrics', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CourierHomePage(
          userName: 'Grace Hopper',
          repository: _FakeCourierDeliveriesRepository(deliveries),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Welcome Grace'), findsOneWidget);
    expect(find.text('Courier workspace'), findsOneWidget);
    expect(find.text('Available'), findsOneWidget);
    expect(find.text('Active'), findsOneWidget);
    expect(find.text('Quick Actions'), findsOneWidget);
    expect(find.text('Deliveries'), findsOneWidget);
    expect(find.text('Scan package'), findsOneWidget);
    expect(find.text('Earnings'), findsOneWidget);
    expect(find.text('Support'), findsOneWidget);
    expect(find.text('Delivery queue'), findsOneWidget);
    expect(find.text('Amoxicillin'), findsNWidgets(2));
    expect(find.text('Paracetamol'), findsOneWidget);
  });

  testWidgets('renders retry state when deliveries fail', (tester) async {
    final repository = _FakeCourierDeliveriesRepository(deliveries)..shouldFail = true;

    await tester.pumpWidget(
      MaterialApp(
        home: CourierHomePage(userName: 'Grace Hopper', repository: repository),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('We couldn’t load deliveries'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
