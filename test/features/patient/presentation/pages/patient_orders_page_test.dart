import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/skeleton.dart';
import 'package:project_aegis_mobile/core/network/api_client.dart';
import 'package:project_aegis_mobile/features/patient/data/repositories/patient_orders_repository_impl.dart';
import 'package:project_aegis_mobile/features/patient/domain/entities/patient_order.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_orders_repository.dart';
import 'package:project_aegis_mobile/features/patient/presentation/pages/patient_orders_page.dart';

void main() {
  testWidgets('renders the patient orders loading state', (tester) async {
    final pendingOrders = Completer<List<PatientOrder>>();

    await tester.pumpWidget(
      MaterialApp(
        home: PatientOrdersPage(
          repository: _FakeOrdersRepository(pendingOrders.future),
        ),
      ),
    );

    expect(find.text('My orders'), findsOneWidget);
    expect(find.byType(SkeletonList), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  test('repository rejects an invalid orders response', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              data: <String, dynamic>{'invalid': true},
            ),
          );
        },
      ),
    );

    final repository = PatientOrdersRepositoryImpl(
      ApiClient(client: dio),
    );

    expect(
      repository.getMyOrders(),
      throwsA(isA<FormatException>()),
    );
  });
}

class _FakeOrdersRepository implements PatientOrdersRepository {
  _FakeOrdersRepository(this.ordersFuture);

  final Future<List<PatientOrder>> ordersFuture;

  @override
  Future<List<PatientOrder>> getMyOrders() => ordersFuture;

  @override
  Future<PatientOrder> getOrder(int orderId) async {
    final orders = await ordersFuture;
    return orders.firstWhere((order) => order.id == orderId);
  }
}
