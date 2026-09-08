import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/core/network/api_client.dart';
import 'package:project_aegis_mobile/features/patient/data/repositories/patient_orders_repository_impl.dart';

void main() {
  test('retrieves a single order from the detail endpoint', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.path, '/orders/42');
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              data: <String, dynamic>{
                'id': 42,
                'medicine_name': 'Paracetamol',
                'quantity': 2,
                'status': 'processing',
              },
            ),
          );
        },
      ),
    );

    final repository = PatientOrdersRepositoryImpl(
      ApiClient(client: dio),
    );

    final order = await repository.getOrder(42);

    expect(order.id, 42);
    expect(order.medicineName, 'Paracetamol');
    expect(order.quantity, 2);
    expect(order.status, 'processing');
  });

  test('rejects an invalid single-order response', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.path, '/orders/42');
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

    expect(repository.getOrder(42), throwsA(isA<FormatException>()));
  });
}
