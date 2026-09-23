import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/core/network/api_client.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/authenticated_user.dart';
import 'package:project_aegis_mobile/features/pharmacist/data/repositories/pharmacist_orders_repository_impl.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/entities/pharmacist_order.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/repositories/pharmacist_orders_repository.dart';
import 'package:project_aegis_mobile/features/pharmacist/presentation/pages/pharmacist_home_page.dart';

class _FakePharmacistOrdersRepository implements PharmacistOrdersRepository {
  _FakePharmacistOrdersRepository(this.orders);

  final List<PharmacistOrder> orders;
  bool shouldFail = false;

  @override
  Future<List<PharmacistOrder>> getOrders() async {
    if (shouldFail) {
      throw Exception('Unable to load orders');
    }
    return orders;
  }
  @override
  Future<PharmacistOrder> getOrder(int orderId) async =>
  Future<PharmacistOrder> markReady(int orderId) async =>
      throw UnimplementedError('markReady is not used by this test');

      orders.firstWhere((order) => order.id == orderId);

  @override
  Future<PharmacistOrder> reviewOrder(int orderId, String status) async =>
      orders.firstWhere((order) => order.id == orderId);

}

void main() {
  const user = AuthenticatedUser(
    id: 1,
    fullName: 'Grace Hopper',
    email: 'grace@example.com',
    phoneNumber: '08000000000',
    role: UserRole.pharmacist,
    accessToken: 'token',
    tokenType: 'bearer',
  );

  final orders = [
    const PharmacistOrder(
      id: 1,
      medicineName: 'Amoxicillin',
      quantity: 2,
      status: 'pending',
      prescriptionRequired: true,
    ),
    const PharmacistOrder(
      id: 2,
      medicineName: 'Paracetamol',
      quantity: 1,
      status: 'processing',
    ),
    const PharmacistOrder(
      id: 3,
      medicineName: 'Ibuprofen',
      quantity: 3,
      status: 'ready_for_delivery',
    ),
  ];

  testWidgets('renders pharmacist dashboard metrics and actions', (tester) async {
    final repository = _FakePharmacistOrdersRepository(orders);

    await tester.pumpWidget(
      MaterialApp(
        home: PharmacistHomePage(
          user: user,
          onLogout: () {},
          ordersRepository: repository,
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Welcome Grace'), findsOneWidget);
    expect(find.text('Pharmacist workspace'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Processing'), findsOneWidget);
    expect(find.text('Ready'), findsNWidgets(2));
    expect(find.text('Orders'), findsNWidgets(2));
    expect(find.text('Inventory'), findsNWidgets(2));
    expect(find.text('Customers'), findsOneWidget);
    expect(find.text('Pharmacy'), findsOneWidget);
    expect(find.text('Recent orders'), findsOneWidget);
    expect(find.text('Amoxicillin'), findsOneWidget);
  });

  testWidgets('renders retry state when orders fail', (tester) async {
    final repository = _FakePharmacistOrdersRepository(orders)
      ..shouldFail = true;

    await tester.pumpWidget(
      MaterialApp(
        home: PharmacistHomePage(
          user: user,
          onLogout: () {},
          ordersRepository: repository,
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('We couldn’t load your pharmacy orders.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  test('parses pharmacist orders from the orders endpoint', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.path, '/orders');
          handler.resolve(
            Response<List<dynamic>>(
              requestOptions: options,
              data: [
                <String, dynamic>{
                  'id': 10,
                  'medicine_name': 'Artemether',
                  'quantity': 2,
                  'status': 'pending',
                  'prescription_required': false,
                },
              ],
            ),
          );
        },
      ),
    );

    final repository = PharmacistOrdersRepositoryImpl(
      ApiClient(client: dio),
    );

    final result = await repository.getOrders();

    expect(result, hasLength(1));
    expect(result.single.id, 10);
    expect(result.single.medicineName, 'Artemether');
    expect(result.single.quantity, 2);
    expect(result.single.status, 'pending');
  });
}
