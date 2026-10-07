import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/courier/domain/entities/courier_delivery.dart';
import 'package:project_aegis_mobile/features/courier/domain/repositories/courier_deliveries_repository.dart';
import 'package:project_aegis_mobile/features/courier/presentation/pages/courier_delivery_details_page.dart';

class _FakeCourierDeliveriesRepository implements CourierDeliveriesRepository {
  _FakeCourierDeliveriesRepository(this.delivery);
  final CourierDelivery delivery;
  int? acceptedOrderId;

  @override
  Future<List<CourierDelivery>> getDeliveries() async => [delivery];

  @override
  Future<List<CourierDelivery>> getDeliveryHistory() async => [delivery];

  @override
  Future<CourierDelivery> getDelivery(int orderId) async => delivery;

  @override
  Future<CourierDelivery> acceptDelivery(int orderId) async {
    acceptedOrderId = orderId;
    return delivery;
  }

  int? startedOrderId;
  int? completedOrderId;

  @override
  Future<CourierDelivery> startDelivery(int orderId) async {
    startedOrderId = orderId;
    return delivery;
  }

  @override
  Future<CourierDelivery> completeDelivery(int orderId) async {
    completedOrderId = orderId;
    return delivery;
  }
}

void main() {
  const delivery = CourierDelivery(
    id: 42,
    medicineName: 'Amoxicillin',
    quantity: 2,
    status: 'ready_for_delivery',
    prescriptionRequired: true,
  );

  testWidgets('renders courier delivery details', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CourierDeliveryDetailsPage(
          orderId: 42,
          repository: _FakeCourierDeliveriesRepository(delivery),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Delivery details'), findsOneWidget);
    expect(find.text('Amoxicillin'), findsOneWidget);
    expect(find.text('Order #42'), findsOneWidget);
    expect(find.text('Ready for pickup'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Required'), findsOneWidget);
    expect(find.text('This order is ready for courier pickup.'), findsOneWidget);
  });

  testWidgets('starts an assigned ready delivery', (tester) async {
    const assignedDelivery = CourierDelivery(
      id: 42,
      medicineName: 'Amoxicillin',
      quantity: 2,
      status: 'ready_for_delivery',
      prescriptionRequired: true,
      assignedToCurrentCourier: true,
    );
    final repository = _FakeCourierDeliveriesRepository(assignedDelivery);

    await tester.pumpWidget(
      MaterialApp(
        home: CourierDeliveryDetailsPage(
          orderId: 42,
          repository: repository,
          canStart: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Start delivery'), findsOneWidget);
    expect(find.text('Accept delivery'), findsNothing);

    await tester.tap(find.text('Start delivery'));
    await tester.pumpAndSettle();

    expect(repository.startedOrderId, 42);
  });

  testWidgets('completes an active delivery', (tester) async {
    const activeDelivery = CourierDelivery(
      id: 42,
      medicineName: 'Amoxicillin',
      quantity: 2,
      status: 'out_for_delivery',
      prescriptionRequired: true,
      assignedToCurrentCourier: true,
    );
    final repository = _FakeCourierDeliveriesRepository(activeDelivery);

    await tester.pumpWidget(
      MaterialApp(
        home: CourierDeliveryDetailsPage(
          orderId: 42,
          repository: repository,
          canComplete: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Complete delivery'), findsOneWidget);
    expect(find.text('Start delivery'), findsNothing);
    expect(find.text('Accept delivery'), findsNothing);

    await tester.tap(find.text('Complete delivery'));
    await tester.pumpAndSettle();

    expect(repository.completedOrderId, 42);
  });

  testWidgets('accepts a ready delivery', (tester) async {
    final repository = _FakeCourierDeliveriesRepository(delivery);

    await tester.pumpWidget(
      MaterialApp(
        home: CourierDeliveryDetailsPage(
          orderId: 42,
          repository: repository,
          canAccept: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Accept delivery'), findsOneWidget);

    await tester.tap(find.text('Accept delivery'));
    await tester.pumpAndSettle();

    expect(repository.acceptedOrderId, 42);
  });
}