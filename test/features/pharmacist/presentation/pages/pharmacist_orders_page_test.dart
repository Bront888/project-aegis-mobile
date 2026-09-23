import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/entities/pharmacist_order.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/repositories/pharmacist_orders_repository.dart';
import 'package:project_aegis_mobile/features/pharmacist/presentation/pages/pharmacist_orders_page.dart';
import 'package:project_aegis_mobile/features/prescription/domain/entities/prescription.dart';
import 'package:project_aegis_mobile/features/prescription/domain/repositories/prescription_repository.dart';

class _FakePharmacistOrdersRepository implements PharmacistOrdersRepository {
  _FakePharmacistOrdersRepository(this.orders);

  final List<PharmacistOrder> orders;
  bool shouldFail = false;

  @override
  Future<List<PharmacistOrder>> getOrders() async {
    if (shouldFail) throw Exception('Unable to load orders');
    return orders;
  }

  @override
  Future<PharmacistOrder> getOrder(int orderId) async {
    if (shouldFail) throw Exception('Unable to load order');
    return orders.firstWhere((order) => order.id == orderId);
  }

  @override
  Future<PharmacistOrder> reviewOrder(int orderId, String status) async {
    return orders.firstWhere((order) => order.id == orderId);
  }

  @override
  Future<PharmacistOrder> markReady(int orderId) async {
    return orders.firstWhere((order) => order.id == orderId);
  }
}

void main() {
  final orders = [
    const PharmacistOrder(
      id: 1,
      medicineName: 'Amoxicillin',
      quantity: 2,
      status: 'pending',
      prescriptionRequired: true,
    ),
    const PharmacistOrder(
      id: 2,
      medicineName: 'Paracetamol',
      quantity: 1,
      status: 'processing',
    ),
  ];

  testWidgets('renders pharmacy orders', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PharmacistOrdersPage(
          repository: _FakePharmacistOrdersRepository(orders),
          prescriptionRepository: _FakePrescriptionRepository(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Orders'), findsOneWidget);
    expect(find.text('Amoxicillin'), findsOneWidget);
    expect(find.text('Paracetamol'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Processing'), findsOneWidget);
    expect(find.text('Prescription'), findsOneWidget);

    await tester.tap(find.text('Amoxicillin'));
    await tester.pumpAndSettle();

    expect(find.text('Order details'), findsOneWidget);
    expect(find.text('Order information'), findsOneWidget);
    expect(find.text('Quantity'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Required'), findsOneWidget);
    expect(find.text('Pending review'), findsOneWidget);
    expect(find.text('prescriptions/1.pdf'), findsOneWidget);
  });

  testWidgets('shows ready-for-delivery action for processing orders', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PharmacistOrdersPage(
          repository: _FakePharmacistOrdersRepository(orders),
          prescriptionRepository: _FakePrescriptionRepository(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    await tester.tap(find.text('Paracetamol'));
    await tester.pumpAndSettle();

    expect(find.text('Mark ready for delivery'), findsOneWidget);

    await tester.tap(find.text('Mark ready for delivery'));
    await tester.pumpAndSettle();

    expect(find.text('Order is ready for delivery.'), findsOneWidget);
  });

  testWidgets('renders empty state', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PharmacistOrdersPage(
          repository: _EmptyPharmacistOrdersRepository(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('No orders yet'), findsOneWidget);
    expect(
      find.text('Orders from your pharmacy will appear here.'),
      findsOneWidget,
    );
  });

  testWidgets('renders retry state when orders fail', (tester) async {
    final repository = _FakePharmacistOrdersRepository(orders)
      ..shouldFail = true;

    await tester.pumpWidget(
      MaterialApp(home: PharmacistOrdersPage(repository: repository)),
    );

    await tester.pumpAndSettle();

    expect(find.text('We couldn’t load your orders'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}

class _EmptyPharmacistOrdersRepository implements PharmacistOrdersRepository {
  const _EmptyPharmacistOrdersRepository();

  @override
  Future<List<PharmacistOrder>> getOrders() async => const [];

  @override
  Future<PharmacistOrder> getOrder(int orderId) async {
    throw Exception('Order not found');
  }

  @override
  Future<PharmacistOrder> reviewOrder(int orderId, String status) async {
    throw Exception('Order not found');
  }

  @override
  Future<PharmacistOrder> markReady(int orderId) async {
    throw Exception('Order not found');
  }
}


class _FakePrescriptionRepository implements PrescriptionRepository {
  @override
  Future<Prescription?> getForOrder(int orderId) async {
    if (orderId != 1) return null;
    return Prescription(
      id: 1,
      patientId: 10,
      orderId: orderId,
      documentReference: 'prescriptions/1.pdf',
      status: 'pending_review',
      submittedAt: DateTime.parse('2026-09-22T10:00:00Z'),
    );
  }

  @override
  Future<Prescription> review(
    int prescriptionId,
    String status, {
    String? reviewNotes,
  }) async {
    return Prescription(
      id: prescriptionId,
      patientId: 10,
      orderId: 1,
      documentReference: 'prescriptions/1.pdf',
      status: status,
      submittedAt: DateTime.parse('2026-09-22T10:00:00Z'),
      reviewedAt: DateTime.parse('2026-09-22T10:05:00Z'),
      reviewedBy: 20,
      reviewNotes: reviewNotes,
    );
  }
}
