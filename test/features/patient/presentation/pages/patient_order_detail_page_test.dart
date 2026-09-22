import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/patient/domain/entities/patient_order.dart';
import 'package:project_aegis_mobile/features/patient/domain/entities/patient_prescription.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_orders_repository.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_prescriptions_repository.dart';
import 'package:project_aegis_mobile/features/patient/presentation/pages/patient_order_detail_page.dart';

void main() {
  testWidgets('renders order details from the repository', (tester) async {
    const order = PatientOrder(
      id: 42,
      medicineName: 'Paracetamol',
      quantity: 2,
      status: 'processing',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PatientOrderDetailPage(
          orderId: 42,
          repository: _FakeOrdersRepository([order]),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Order details'), findsOneWidget);
    expect(find.byTooltip('Refresh order'), findsOneWidget);
    expect(find.text('Paracetamol'), findsNWidgets(2));
    expect(find.text('Order #42'), findsOneWidget);
    expect(find.text('Being prepared'), findsOneWidget);
    expect(
      find.text('The pharmacy is preparing your medicine.'),
      findsOneWidget,
    );
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('shows prescription submission for prescription orders', (
    tester,
  ) async {
    const order = PatientOrder(
      id: 42,
      medicineName: 'Amoxicillin',
      quantity: 1,
      status: 'pending',
      prescriptionRequired: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PatientOrderDetailPage(
          orderId: 42,
          repository: _FakeOrdersRepository([order]),
          prescriptionRepository: _FakePrescriptionsRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Prescription required'), findsOneWidget);
    expect(find.text('Prescription reference'), findsOneWidget);
    expect(find.text('Submit prescription'), findsOneWidget);
  });

  testWidgets('renders retry state when order loading fails', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PatientOrderDetailPage(
          orderId: 42,
          repository: _FakeOrdersRepository([], fail: true),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('We couldn’t load this order'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}

class _FakeOrdersRepository implements PatientOrdersRepository {
  _FakeOrdersRepository(this.orders, {this.fail = false});

  final List<PatientOrder> orders;
  final bool fail;

  @override
  Future<List<PatientOrder>> getMyOrders() async => orders;

  @override
  Future<PatientOrder> getOrder(int orderId) async {
    if (fail) {
      throw Exception('network failure');
    }

    return orders.firstWhere((order) => order.id == orderId);
  }
}

class _FakePrescriptionsRepository implements PatientPrescriptionsRepository {
  PatientPrescription? prescription;

  @override
  Future<PatientPrescription?> getForOrder(int orderId) async => prescription;

  @override
  Future<PatientPrescription> submit({
    required int orderId,
    required String documentReference,
  }) async {
    return prescription = PatientPrescription(
      id: 1,
      orderId: orderId,
      documentReference: documentReference,
      status: 'pending_review',
    );
  }
}
