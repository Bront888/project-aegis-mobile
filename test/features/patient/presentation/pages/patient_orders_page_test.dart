import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/core/network/api_client.dart';
import 'package:project_aegis_mobile/features/patient/data/repositories/patient_orders_repository_impl.dart';
import 'package:project_aegis_mobile/features/patient/presentation/pages/patient_orders_page.dart';

void main() {
  testWidgets('renders the patient orders loading state', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PatientOrdersPage(),
      ),
    );

    expect(find.text('My orders'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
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
