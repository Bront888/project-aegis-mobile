import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/authenticated_user.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/entities/pharmacist_order.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/repositories/pharmacist_orders_repository.dart';
import 'package:project_aegis_mobile/features/pharmacist/presentation/pages/pharmacist_home_page.dart';

class _FakePharmacistOrdersRepository implements PharmacistOrdersRepository {
  _FakePharmacistOrdersRepository(this.orders);

  final List<PharmacistOrder> orders;

  @override
  Future<List<PharmacistOrder>> getOrders() async => orders;
}

const user = AuthenticatedUser(
  id: 7,
  fullName: 'Grace Hopper',
  email: 'grace@example.com',
  phoneNumber: '08000000000',
  role: UserRole.pharmacist,
  accessToken: 'token',
  tokenType: 'bearer',
);

void main() {
  testWidgets('renders pharmacist dashboard metrics and actions', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: PharmacistHomePage(
          user: user,
          onLogout: () {},
          ordersRepository: _FakePharmacistOrdersRepository(
            const [
              PharmacistOrder(
                id: 1,
                medicineName: 'Amoxicillin',
                quantity: 2,
                status: 'pending',
              ),
              PharmacistOrder(
                id: 2,
                medicineName: 'Paracetamol',
                quantity: 1,
                status: 'processing',
              ),
              PharmacistOrder(
                id: 3,
                medicineName: 'Ibuprofen',
                quantity: 3,
                status: 'ready_for_delivery',
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Welcome Grace'), findsOneWidget);
    expect(find.text('Pharmacist workspace'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Processing'), findsOneWidget);
    expect(find.text('Ready'), findsOneWidget);
    expect(find.text('Orders'), findsOneWidget);
    expect(find.text('Inventory'), findsOneWidget);
    expect(find.text('Customers'), findsOneWidget);
    expect(find.text('Pharmacy'), findsOneWidget);
    expect(find.text('Recent orders'), findsOneWidget);
    expect(find.text('Amoxicillin'), findsOneWidget);
  });

  testWidgets('renders retry state when orders fail', (tester) async {
    final repository = _FailingRepository();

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
}

class _FailingRepository implements PharmacistOrdersRepository {
  @override
  Future<List<PharmacistOrder>> getOrders() {
    return Future<List<PharmacistOrder>>.error(Exception('network'));
  }
}
