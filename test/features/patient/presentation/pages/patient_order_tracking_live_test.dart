import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/state_views.dart';
import 'package:project_aegis_mobile/features/patient/domain/entities/patient_order.dart';
import 'package:project_aegis_mobile/features/patient/domain/entities/patient_prescription.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_orders_repository.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_prescriptions_repository.dart';
import 'package:project_aegis_mobile/features/patient/presentation/pages/patient_order_detail_page.dart';

PatientOrder _order(String status) => PatientOrder(
      id: 42,
      medicineName: 'Paracetamol',
      quantity: 2,
      status: status,
    );

/// Answers each call with the next scripted result: an order status, or an
/// error when the entry is null.
class _Scripted implements PatientOrdersRepository {
  _Scripted(this.script);

  final List<String?> script;
  int calls = 0;

  @override
  Future<List<PatientOrder>> getMyOrders() async => const [];

  @override
  Future<PatientOrder> getOrder(int orderId) async {
    final step = script[calls < script.length ? calls : script.length - 1];
    calls++;
    if (step == null) throw Exception('offline');
    return _order(step);
  }
}

class _NoPrescriptions implements PatientPrescriptionsRepository {
  @override
  Future<PatientPrescription?> getForOrder(int orderId) async => null;

  @override
  Future<PatientPrescription> submit({
    required int orderId,
    required String documentReference,
  }) =>
      throw UnimplementedError();
}

Widget _host(_Scripted repository) => MaterialApp(
      home: PatientOrderDetailPage(
        orderId: 42,
        repository: repository,
        prescriptionRepository: _NoPrescriptions(),
      ),
    );

void main() {
  testWidgets('the order moves forward on screen without a manual refresh',
      (tester) async {
    final repository = _Scripted(['processing', 'out_for_delivery']);
    await tester.pumpWidget(_host(repository));
    await tester.pump();
    await tester.pump();

    expect(find.text('Being prepared'), findsOneWidget);

    await tester.pump(const Duration(seconds: 11));
    await tester.pump();

    expect(find.text('Out for delivery'), findsOneWidget);
    expect(find.text('Being prepared'), findsNothing);
    expect(repository.calls, greaterThanOrEqualTo(2));
  });

  testWidgets('a delivered order stops being polled', (tester) async {
    final repository = _Scripted(['delivered']);
    await tester.pumpWidget(_host(repository));
    await tester.pump();
    await tester.pump();
    final callsAfterLoad = repository.calls;

    await tester.pump(const Duration(seconds: 60));

    expect(find.text('Delivered'), findsWidgets);
    expect(repository.calls, callsAfterLoad);
  });

  testWidgets('a failed refresh keeps the last update and says so',
      (tester) async {
    final repository = _Scripted(['processing', null]);
    await tester.pumpWidget(_host(repository));
    await tester.pump();
    await tester.pump();

    await tester.pump(const Duration(seconds: 11));
    await tester.pump();

    expect(find.text('Being prepared'), findsOneWidget);
    expect(find.byType(StaleBanner), findsOneWidget);
  });

  testWidgets('a failed delivery is explained', (tester) async {
    await tester.pumpWidget(_host(_Scripted(['delivery_failed'])));
    await tester.pump();
    await tester.pump();

    expect(find.text('Delivery failed'), findsOneWidget);
    expect(
      find.text('We could not deliver this order. The pharmacy will be in touch.'),
      findsOneWidget,
    );
  });
}
