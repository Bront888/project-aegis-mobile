import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/pages/authenticated_section_page.dart';
import 'package:project_aegis_mobile/app/router/app.router.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/authenticated_user.dart';
import 'package:project_aegis_mobile/features/patient/domain/entities/patient_order.dart';
import 'package:project_aegis_mobile/features/patient/domain/entities/patient_care_update.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_care_repository.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_orders_repository.dart';
import 'package:project_aegis_mobile/features/patient/presentation/pages/patient_home_page.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/entities/pharmacist_order.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/entities/inventory_item.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/entities/pharmacist_stats.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/repositories/pharmacist_inventory_repository.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/repositories/pharmacist_orders_repository.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/repositories/pharmacist_stats_repository.dart';
import 'package:project_aegis_mobile/features/pharmacist/presentation/pages/pharmacist_home_page.dart';
import 'package:project_aegis_mobile/features/courier/domain/entities/courier_balance.dart';
import 'package:project_aegis_mobile/features/courier/domain/entities/courier_job.dart';
import 'package:project_aegis_mobile/features/courier/domain/entities/courier_stats.dart';
import 'package:project_aegis_mobile/features/courier/domain/repositories/courier_jobs_repository.dart';
import 'package:project_aegis_mobile/features/courier/domain/repositories/courier_stats_repository.dart';
import 'package:project_aegis_mobile/features/courier/presentation/pages/courier_home_page.dart';

class _FakePatientOrdersRepository implements PatientOrdersRepository {
  @override
  Future<List<PatientOrder>> getMyOrders() async => const [];

  @override
  Future<PatientOrder> getOrder(int orderId) async => const PatientOrder(
        id: 1,
        medicineName: 'Test medicine',
        quantity: 1,
        status: 'pending',
      );
}

class _FakePatientCareRepository implements PatientCareRepository {
  @override
  Future<List<PatientCareUpdate>> getUpdates() async => const [];
}

class _FakePharmacistOrdersRepository implements PharmacistOrdersRepository {
  @override
  Future<List<PharmacistOrder>> getOrders() async => const [];

  @override
  Future<PharmacistOrder> getOrder(int orderId) async =>
      throw UnimplementedError('getOrder is not used by router tests');

  @override
  Future<PharmacistOrder> reviewOrder(int orderId, String status) async =>
      throw UnimplementedError('reviewOrder is not used by router tests');
}

class _FakePharmacistStatsRepository implements PharmacistStatsRepository {
  @override
  Future<PharmacistStats> getStats({int days = 7}) async => const PharmacistStats(
        rangeDays: 7,
        totalOrders: 0,
        prescriptionOrders: 0,
        revenueKobo: 0,
        queue: PharmacistQueue(
          pending: 0,
          processing: 0,
          readyForDelivery: 0,
          prescriptionsAwaitingReview: 0,
        ),
        statusBreakdown: [],
        ordersPerDay: [],
        revenuePerDay: [],
        topMedicines: [],
      );
}

class _FakePharmacistInventoryRepository
    implements PharmacistInventoryRepository {
  @override
  Future<List<InventoryItem>> list() async => const [];

  @override
  Future<InventoryItem> save({
    required int medicineId,
    required int priceKobo,
    required int stockQuantity,
    required bool isAvailable,
  }) async =>
      InventoryItem(
        medicineId: medicineId,
        name: 'Test',
        priceKobo: priceKobo,
        stockQuantity: stockQuantity,
        isAvailable: isAvailable,
      );

  @override
  Future<void> remove(int medicineId) async {}
}

class _FakeCourierStatsRepository implements CourierStatsRepository {
  @override
  Future<CourierStats> getStats({int days = 7}) async => const CourierStats(
        rangeDays: 7,
        deliveries: 0,
        earningsKobo: 0,
        averageEarningKobo: 0,
        activeDeliveries: 0,
        availableJobs: 0,
        deliveriesPerDay: [],
      );
}

class _FakeCourierBalanceRepository implements CourierBalanceRepository {
  @override
  Future<CourierBalance> getBalance() async =>
      const CourierBalance(balanceKobo: 0, earnedThisMonthKobo: 0);
}

class _FakeCourierJobsRepository implements CourierJobsRepository {
  @override
  Future<CourierJobsSnapshot> getJobs() async => const CourierJobsSnapshot();

  @override
  Future<void> acceptJob(int orderId) async {}

  @override
  Future<void> startDelivery(int orderId) async {}

  @override
  Future<void> completeDelivery(int orderId, {required String deliveryCode}) async {}

  @override
  Future<void> reportFailed(
    int orderId, {
    required FailureReason reason,
    required bool calledPatient,
    String? note,
  }) async {}
}

void main() {
  const baseUser = AuthenticatedUser(
    id: 1,
    fullName: 'Test User',
    email: 'test@example.com',
    phoneNumber: '08000000000',
    role: UserRole.patient,
    accessToken: 'token',
    tokenType: 'bearer',
  );

  Future<void> pumpRoleHome(WidgetTester tester, UserRole role) async {
    final user = AuthenticatedUser(
      id: baseUser.id,
      fullName: baseUser.fullName,
      email: baseUser.email,
      phoneNumber: baseUser.phoneNumber,
      role: role,
      accessToken: baseUser.accessToken,
      tokenType: baseUser.tokenType,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AppRouter.authenticatedHome(
          user: user,
          onLogout: () {},
          patientOrdersRepository: role == UserRole.patient
              ? _FakePatientOrdersRepository()
              : null,
          patientCareRepository: role == UserRole.patient
              ? _FakePatientCareRepository()
              : null,
          pharmacistOrdersRepository: role == UserRole.pharmacist
              ? _FakePharmacistOrdersRepository()
              : null,
          pharmacistStatsRepository: role == UserRole.pharmacist
              ? _FakePharmacistStatsRepository()
              : null,
          pharmacistInventoryRepository: role == UserRole.pharmacist
              ? _FakePharmacistInventoryRepository()
              : null,
          courierStatsRepository:
              role == UserRole.courier ? _FakeCourierStatsRepository() : null,
          courierJobsRepository:
              role == UserRole.courier ? _FakeCourierJobsRepository() : null,
          courierBalanceRepository:
              role == UserRole.courier ? _FakeCourierBalanceRepository() : null,
          adminVerificationPage: role == UserRole.admin
              ? const AuthenticatedSectionPage(
                  title: 'Professional Verification',
                  subtitle: 'Test placeholder',
                  icon: Icons.verified_user_outlined,
                )
              : null,
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('routes patient to patient destination', (tester) async {
    await pumpRoleHome(tester, UserRole.patient);

    expect(find.byType(PatientHomePage), findsOneWidget);
    expect(find.text('OSBRONT'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) =>
            w is Text &&
            RegExp(r'^Good (morning|afternoon|evening), Test$')
                .hasMatch(w.data ?? ''),
      ),
      findsOneWidget,
    );
  });

  testWidgets('routes pharmacist to pharmacist dashboard', (tester) async {
    await pumpRoleHome(tester, UserRole.pharmacist);

    expect(find.byType(PharmacistHomePage), findsOneWidget);
    expect(find.text('Welcome Test'), findsOneWidget);
    expect(find.text('Pharmacist workspace'), findsOneWidget);
    expect(find.text('Quick Actions'), findsOneWidget);
  });

  testWidgets('routes courier to courier destination', (tester) async {
    await pumpRoleHome(tester, UserRole.courier);

    expect(find.byType(CourierHomePage), findsOneWidget);
    expect(find.text('Hello, Test'), findsOneWidget);
    expect(find.text('Deliveries'), findsOneWidget);
    expect(find.text('Earnings'), findsOneWidget);
  });

  testWidgets('routes admin to admin console', (tester) async {
    await pumpRoleHome(tester, UserRole.admin);

    expect(find.text('Welcome Test'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
    expect(find.text('Manage users'), findsOneWidget);
  });

  test('allows a role to access only its authorized route', () {
    for (final role in UserRole.values) {
      final authorizedRoute = AppRouter.authorizedRoute(role);

      expect(
        AppRouter.canAccessRoute(role: role, route: authorizedRoute),
        isTrue,
      );

      for (final otherRole in UserRole.values) {
        if (otherRole == role) continue;

        final otherRoute = AppRouter.authorizedRoute(otherRole);
        expect(
          AppRouter.canAccessRoute(role: role, route: otherRoute),
          isFalse,
        );
      }
    }
  });

  test('denies protected routes without an authenticated user', () {
    for (final role in UserRole.values) {
      final route = AppRouter.authorizedRoute(role);

      expect(
        AppRouter.canAccessAuthenticated(user: null, route: route),
        isFalse,
      );
    }
  });

  test('allows only the authenticated user role route', () {
    for (final role in UserRole.values) {
      final user = AuthenticatedUser(
        id: baseUser.id,
        fullName: baseUser.fullName,
        email: baseUser.email,
        phoneNumber: baseUser.phoneNumber,
        role: role,
        accessToken: baseUser.accessToken,
        tokenType: baseUser.tokenType,
      );

      for (final targetRole in UserRole.values) {
        final route = AppRouter.authorizedRoute(targetRole);
        final expected = role == targetRole;

        expect(
          AppRouter.canAccessAuthenticated(user: user, route: route),
          expected,
        );
      }
    }
  });
}