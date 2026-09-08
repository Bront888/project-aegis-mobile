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
    final repository = PatientOrdersRepositoryImpl(
      ApiClient(
        client: _FakeDio(),
      ),
    );

    expect(
      repository.getMyOrders(),
      throwsA(isA<FormatException>()),
    );
  });
}

class _FakeDio extends Dio {
  @override
  Future<Response<T>> get<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      data: <String, dynamic>{'invalid': true} as T,
    );
  }
}
