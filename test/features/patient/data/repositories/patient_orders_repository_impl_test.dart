import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/core/network/api_client.dart';
import 'package:project_aegis_mobile/features/patient/data/repositories/patient_orders_repository_impl.dart';

void main() {
  test('retrieves a single order from the detail endpoint', () async {
    final repository = PatientOrdersRepositoryImpl(
      ApiClient(client: _FakeDio()),
    );

    final order = await repository.getOrder(42);

    expect(order.id, 42);
    expect(order.medicineName, 'Paracetamol');
    expect(order.quantity, 2);
    expect(order.status, 'processing');
  });

  test('rejects an invalid single-order response', () async {
    final repository = PatientOrdersRepositoryImpl(
      ApiClient(client: _FakeDio(invalidDetailResponse: true)),
    );

    expect(repository.getOrder(42), throwsA(isA<FormatException>()));
  });
}

class _FakeDio extends Dio {
  _FakeDio({this.invalidDetailResponse = false});

  final bool invalidDetailResponse;

  @override
  Future<Response<T>> get<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    expect(path, '/orders/42');

    return Response<T>(
      requestOptions: RequestOptions(path: path),
      data: (invalidDetailResponse
              ? <String, dynamic>{'invalid': true}
              : <String, dynamic>{
                  'id': 42,
                  'medicine_name': 'Paracetamol',
                  'quantity': 2,
                  'status': 'processing',
                })
          as T,
    );
  }
}
