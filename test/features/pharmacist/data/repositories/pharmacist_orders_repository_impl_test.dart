import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/core/network/api_client.dart';
import 'package:project_aegis_mobile/features/pharmacist/data/repositories/pharmacist_orders_repository_impl.dart';

void main() {
  test('retrieves pharmacist orders from the orders endpoint', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.path, '/orders');
          handler.resolve(
            Response<List<dynamic>>(
              requestOptions: options,
              data: <dynamic>[
                <String, dynamic>{
                  'id': 7,
                  'medicine_name': 'Amoxicillin',
                  'quantity': 2,
                  'status': 'pending',
                  'prescription_required': true,
                },
              ],
            ),
          );
        },
      ),
    );

    final repository = PharmacistOrdersRepositoryImpl(ApiClient(client: dio));
    final orders = await repository.getOrders();

    expect(orders, hasLength(1));
    expect(orders.single.id, 7);
    expect(orders.single.medicineName, 'Amoxicillin');
    expect(orders.single.quantity, 2);
    expect(orders.single.status, 'pending');
    expect(orders.single.prescriptionRequired, isTrue);
  });

  test('rejects an invalid pharmacist orders response', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              data: <String, dynamic>{'orders': <dynamic>[]},
            ),
          );
        },
      ),
    );

    final repository = PharmacistOrdersRepositoryImpl(ApiClient(client: dio));

    expect(repository.getOrders(), throwsA(isA<FormatException>()));
  });
  test('retrieves a pharmacist order by id', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.path, '/orders/7');
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              data: <String, dynamic>{
                'id': 7,
                'medicine_name': 'Amoxicillin',
                'quantity': 2,
                'status': 'processing',
                'prescription_required': true,
              },
            ),
          );
        },
      ),
    );

    final repository = PharmacistOrdersRepositoryImpl(ApiClient(client: dio));
    final order = await repository.getOrder(7);

    expect(order.id, 7);
    expect(order.medicineName, 'Amoxicillin');
    expect(order.quantity, 2);
    expect(order.status, 'processing');
    expect(order.prescriptionRequired, isTrue);
  });

  test('submits a pharmacist order review', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.path, '/orders/7/review');
          expect(options.data, <String, dynamic>{'status': 'processing'});
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              data: <String, dynamic>{
                'id': 7,
                'medicine_name': 'Amoxicillin',
                'quantity': 2,
                'status': 'processing',
                'prescription_required': false,
              },
            ),
          );
        },
      ),
    );

    final repository = PharmacistOrdersRepositoryImpl(ApiClient(client: dio));
    final order = await repository.reviewOrder(7, 'processing');

    expect(order.id, 7);
    expect(order.status, 'processing');
  });

  test('rejects an invalid pharmacist order response', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response<List<dynamic>>(
              requestOptions: options,
              data: <dynamic>[],
            ),
          );
        },
      ),
    );

    final repository = PharmacistOrdersRepositoryImpl(ApiClient(client: dio));

    expect(repository.getOrder(7), throwsA(isA<FormatException>()));
  });


  test('marks order ready for delivery', () async {
    final dio = Dio(BaseOptions());
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.path = '/orders/7/ready';
          options.method = 'POST';
          handler.resolve(
            Response(
              requestOptions: options,
              data: <String, dynamic>{
                'id': 7,
                'medicine_name': 'Paracetamol',
                'quantity': 2,
                'status': 'ready_for_delivery',
                'prescription_required': false,
              },
            ),
          );
        },
      ),
    );

    final repository = PharmacistOrdersRepositoryImpl(ApiClient(client: dio));
    final order = await repository.markReady(7);

    expect(order.id, 7);
    expect(order.status, 'ready_for_delivery');
  });

}
