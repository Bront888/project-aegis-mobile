import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/entities/pharmacist_order.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/repositories/pharmacist_orders_repository.dart';
import 'package:project_aegis_mobile/features/pharmacist/presentation/pages/pharmacist_order_detail_page.dart';
import 'package:project_aegis_mobile/features/prescription/domain/entities/prescription.dart';
import 'package:project_aegis_mobile/features/prescription/domain/repositories/prescription_repository.dart';

const _lines = [
  PharmacistOrderLine(
    medicineName: 'Amoxicillin 500 mg',
    quantity: 2,
    unitPriceKobo: 450000,
  ),
];

PharmacistOrder _order({
  String status = 'pending',
  bool rx = true,
  String? review = 'pending',
  bool? paymentAllowed = false,
  int? payout = 948600,
}) =>
    PharmacistOrder(
      id: 9,
      medicineName: 'Amoxicillin 500 mg',
      quantity: 2,
      status: status,
      prescriptionRequired: rx,
      items: _lines,
      subtotalKobo: 900000,
      pharmacyPayoutKobo: payout,
      prescriptionReview: review,
      paymentAllowed: paymentAllowed,
    );

class _Orders implements PharmacistOrdersRepository {
  _Orders(this.order);

  PharmacistOrder order;
  Object? reviewFailure;
  String? reviewedWith;

  @override
  Future<List<PharmacistOrder>> getOrders() async => [order];

  @override
  Future<PharmacistOrder> getOrder(int orderId) async => order;

  @override
  Future<PharmacistOrder> reviewOrder(int orderId, String status) async {
    reviewedWith = status;
    if (reviewFailure != null) throw reviewFailure!;
    return order;
  }
}

class _Prescriptions implements PrescriptionRepository {
  _Prescriptions(this.status);

  String status;
  String? reviewedWith;

  Prescription get _p => Prescription(
        id: 3,
        patientId: 1,
        orderId: 9,
        documentReference: 'docs/rx.pdf',
        status: status,
        submittedAt: DateTime(2026, 11, 2),
      );

  @override
  Future<Prescription?> getForOrder(int orderId) async => _p;

  @override
  Future<Prescription> review(
    int prescriptionId,
    String status, {
    String? reviewNotes,
  }) async {
    reviewedWith = status;
    this.status = status;
    return _p;
  }
}

Widget _host(_Orders orders, _Prescriptions prescriptions) => MaterialApp(
      home: PharmacistOrderDetailPage(
        orderId: 9,
        repository: orders,
        prescriptionRepository: prescriptions,
      ),
    );

void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets('lists the items and the pharmacy share, not the fees',
      (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(_host(_Orders(_order()), _Prescriptions('pending_review')));
    await tester.pumpAndSettle();

    expect(find.text('Items'), findsOneWidget);
    expect(find.text('2 × Amoxicillin 500 mg'), findsOneWidget);
    expect(find.text('₦9,000'), findsWidgets);
    expect(find.text('Your share'), findsOneWidget);
    expect(find.text('₦9,486'), findsOneWidget);
    expect(find.textContaining('Service fee'), findsNothing);
    expect(find.textContaining('Delivery fee'), findsNothing);
    expect(find.textContaining('Commission'), findsNothing);
  });

  testWidgets('an unreviewed prescription tells the pharmacist to check first',
      (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(_host(_Orders(_order()), _Prescriptions('pending_review')));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('The patient can only pay after you approve it'),
      findsOneWidget,
    );
  });

  testWidgets('after approval the note says the patient can pay', (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(_host(
      _Orders(_order(review: 'approved', paymentAllowed: true)),
      _Prescriptions('approved'),
    ));
    await tester.pumpAndSettle();

    expect(find.textContaining('Waiting for the patient to pay'), findsOneWidget);
  });

  testWidgets('approving a prescription calls the review endpoint',
      (tester) async {
    useTallScreen(tester);
    final prescriptions = _Prescriptions('pending_review');
    await tester.pumpWidget(_host(_Orders(_order()), prescriptions));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();

    expect(prescriptions.reviewedWith, 'approved');
  });

  testWidgets('Process is locked until the prescription is approved',
      (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(_host(_Orders(_order()), _Prescriptions('pending_review')));
    await tester.pumpAndSettle();

    final process = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Process order'),
    );
    expect(process.onPressed, isNull);
  });

  testWidgets('processing an unpaid order explains the 409 in plain words',
      (tester) async {
    useTallScreen(tester);
    final options = RequestOptions(path: '/orders/9/transition');
    final orders = _Orders(_order(review: 'approved', paymentAllowed: true))
      ..reviewFailure = DioException(
        requestOptions: options,
        response: Response<dynamic>(
          requestOptions: options,
          statusCode: 409,
          data: {'detail': 'Payment required'},
        ),
      );
    await tester.pumpWidget(_host(orders, _Prescriptions('approved')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Process order'));
    await tester.pumpAndSettle();

    expect(find.textContaining('The patient has not paid yet'), findsOneWidget);
  });

  testWidgets('an old free-text order shows no items card', (tester) async {
    useTallScreen(tester);
    final old = PharmacistOrder(
      id: 9,
      medicineName: 'Paracetamol',
      quantity: 1,
      status: 'pending',
    );
    await tester.pumpWidget(_host(_Orders(old), _Prescriptions('approved')));
    await tester.pumpAndSettle();

    expect(find.text('Items'), findsNothing);
    expect(find.text('Your share'), findsNothing);
  });
}
