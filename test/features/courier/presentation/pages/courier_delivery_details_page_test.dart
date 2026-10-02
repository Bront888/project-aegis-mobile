import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/courier/domain/entities/courier_delivery.dart';
import 'package:project_aegis_mobile/features/courier/domain/repositories/courier_deliveries_repository.dart';
import 'package:project_aegis_mobile/features/courier/presentation/pages/courier_delivery_details_page.dart';

class _FakeCourierDeliveriesRepository implements CourierDeliveriesRepository {
  const _FakeCourierDeliveriesRepository(this.delivery);
  final CourierDelivery delivery;

  @override
  Future<List<CourierDelivery>> getDeliveries() async => [delivery];

  @override
  Future<CourierDelivery> getDelivery(int orderId) async => delivery;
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
          repository: const _FakeCourierDeliveriesRepository(delivery),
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
}