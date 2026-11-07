import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/emergency_badge.dart';
import 'package:project_aegis_mobile/features/courier/domain/entities/courier_job.dart';
import 'package:project_aegis_mobile/features/patient/data/models/patient_order_model.dart';
import 'package:project_aegis_mobile/features/pharmacist/data/models/pharmacist_order_model.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/entities/pharmacist_order.dart';
import 'package:project_aegis_mobile/features/pharmacist/presentation/pages/pharmacist_orders_page.dart';

Map<String, dynamic> _patient({Object? emergency}) => {
      'id': 1,
      'medicine_name': 'Paracetamol',
      'quantity': 2,
      'status': 'pending',
      if (emergency != null) 'is_emergency': emergency,
    };

PharmacistOrder _order(int id, {bool emergency = false}) => PharmacistOrder(
      id: id,
      medicineName: 'M$id',
      quantity: 1,
      status: 'pending',
      isEmergency: emergency,
    );

void main() {
  group('reading is_emergency', () {
    test('only a real true counts', () {
      expect(PatientOrderModel.fromJson(_patient(emergency: true)).isEmergency, isTrue);
      expect(PatientOrderModel.fromJson(_patient(emergency: false)).isEmergency, isFalse);
      expect(PatientOrderModel.fromJson(_patient()).isEmergency, isFalse);
      expect(PatientOrderModel.fromJson(_patient(emergency: 'true')).isEmergency, isFalse);
      expect(PatientOrderModel.fromJson(_patient(emergency: 1)).isEmergency, isFalse);
    });

    test('pharmacist orders read it the same way', () {
      Map<String, dynamic> json(Object? v) => {
            'id': 1,
            'medicine_name': 'X',
            'quantity': 1,
            'status': 'pending',
            if (v != null) 'is_emergency': v,
          };
      expect(PharmacistOrderModel.fromJson(json(true)).isEmergency, isTrue);
      expect(PharmacistOrderModel.fromJson(json(null)).isEmergency, isFalse);
      expect(PharmacistOrderModel.fromJson(json('yes')).isEmergency, isFalse);
    });
  });

  test('the pharmacist queue puts emergency orders first, then oldest first', () {
    final groups = PharmacistOrdersPage.group([
      _order(1),
      _order(2, emergency: true),
      _order(3),
      _order(4, emergency: true),
    ]);

    expect(
      groups[QueueGroup.needsYou]!.map((o) => o.id),
      [2, 4, 1, 3],
    );
  });

  test('courier jobs list emergency first and keep the rest in order', () {
    const snapshot = CourierJobsSnapshot(
      available: [
        CourierJob(id: 1, summary: 'a', status: 'ready_for_delivery'),
        CourierJob(id: 2, summary: 'b', status: 'ready_for_delivery', isEmergency: true),
        CourierJob(id: 3, summary: 'c', status: 'ready_for_delivery'),
      ],
    );

    expect(snapshot.emergencyFirst.available.map((j) => j.id), [2, 1, 3]);
  });

  test('copyWith keeps the emergency flag', () {
    const job = CourierJob(
      id: 1,
      summary: 'a',
      status: 'ready_for_delivery',
      isEmergency: true,
    );
    expect(job.copyWith(status: 'out_for_delivery').isEmergency, isTrue);
  });

  testWidgets('the notice and badge say what the contract requires', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(children: [EmergencyBadge(), EmergencyNotice()]),
        ),
      ),
    );

    expect(find.text('Emergency'), findsOneWidget);
    expect(
      find.text('OSBRONT is not an emergency service. In a medical emergency call 112.'),
      findsOneWidget,
    );
  });
}
