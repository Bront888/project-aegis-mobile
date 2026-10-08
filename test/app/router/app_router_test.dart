import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/pages/authenticated_section_page.dart';
import 'package:project_aegis_mobile/app/router/app.router.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/authenticated_user.dart';
import 'package:project_aegis_mobile/features/courier/domain/entities/courier_delivery.dart';
import 'package:project_aegis_mobile/features/courier/domain/entities/courier_profile.dart';
import 'package:project_aegis_mobile/features/courier/domain/entities/courier_earnings.dart';
import 'package:project_aegis_mobile/features/courier/domain/repositories/courier_deliveries_repository.dart';
import 'package:project_aegis_mobile/features/courier/domain/repositories/courier_profile_repository.dart';
import 'package:project_aegis_mobile/features/courier/domain/repositories/courier_earnings_repository.dart';
import 'package:project_aegis_mobile/features/courier/presentation/pages/courier_home_page.dart';
import 'package:project_aegis_mobile/features/patient/domain/entities/patient_order.dart';
import 'package:project_aegis_mobile/features/patient/domain/entities/patient_care_update.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_care_repository.dart';
import 'package:project_aegis_mobile/features/patient/domain/repositories/patient_orders_repository.dart';
import 'package:project_aegis_mobile/features/patient/presentation/pages/patient_home_page.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/entities/pharmacist_order.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/repositories/pharmacist_orders_repository.dart';
import 'package:project_aegis_mobile/features/pharmacist/presentation/pages/pharmacist_home_page.dart';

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

class _FakeCourierDeliveriesRepository implements CourierDeliveriesRepository {
  @override
  Future<List<CourierDelivery>> getDeliveries() async => const [];

  @override
  Future<List<CourierDelivery>> getDeliveryHistory() async => const [];

  @override
  Future<CourierDelivery> getDelivery(int orderId) async => const CourierDelivery(
        id: 1,
        medicineName: 'Test medicine',
        quantity: 1,
        status: 'ready_for_delivery',
      );

  @override
  Future<CourierDelivery> acceptDelivery(int orderId) async =>
      throw UnimplementedError('acceptDelivery is not used by router tests');

  @override
  Future<CourierDelivery> startDelivery(int orderId) async =>
      throw UnimplementedError('startDelivery is not used by router tests');
  @override
  Future<CourierDelivery> completeDelivery(int orderId) async =>
      throw UnimplementedError('completeDelivery is not used by this test');
}


class _FakeCourierProfileRepository implements CourierProfileRepository {
  @override
  Future<CourierProfile> getMyProfile() async => const CourierProfile(
        userId: 1,
        fullName: 'Test User',
        email: 'test@example.com',
        phoneNumber: '08000000000',
        governmentIdType: 'National ID',
        vehicleType: 'Motorcycle',
        vehicleRegistrationNumber: 'TEST-123',
        driverLicenseNumber: 'DL-123',
        driverLicenseExpiryDate: '2030-01-01',
        deliveryCoverageArea: 'Test Area',
        emergencyContactName: 'Test Contact',
        emergencyContactRelationship: 'Sibling',
        emergencyContactPhone: '08000000001',
        verificationStatus: 'verified',
      );
}

class _FakeCourierEarningsRepository implements CourierEarningsRepository {
  @override
  Future<CourierEarningsSummary> getSummary() async =>
      const CourierEarningsSummary(
        availableBalanceKobo: 0,
        pendingEarningsKobo: 0,
        totalEarnedKobo: 0,
        currency: 'NGN',
        recentEarnings: [],
      );

  @override
  Future<List<CourierEarning>> getHistory() async => const [];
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

  @override
  Future<PharmacistOrder> markReady(int orderId) async =>
      throw UnimplementedError('markReady is not used by router tests');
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
          courierDeliveriesRepository: role == UserRole.courier
              ? _FakeCourierDeliveriesRepository()
              : null,
          courierProfileRepository: role == UserRole.courier
              ? _FakeCourierProfileRepository()
              : null,
          courierEarningsRepository: role == UserRole.courier
              ? _FakeCourierEarningsRepository()
              : null,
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
    expect(find.text('Welcome Test'), findsOneWidget);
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
    expect(find.text('Welcome Test'), findsOneWidget);
    expect(find.text('Courier workspace'), findsOneWidget);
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
