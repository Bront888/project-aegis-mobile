import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/courier/domain/entities/courier_profile.dart';
import 'package:project_aegis_mobile/features/courier/domain/repositories/courier_profile_repository.dart';
import 'package:project_aegis_mobile/features/courier/presentation/pages/courier_profile_page.dart';

class _FakeCourierProfileRepository implements CourierProfileRepository {
  _FakeCourierProfileRepository(this.profile);
  final CourierProfile profile;
  bool shouldFail = false;

  @override
  Future<CourierProfile> getMyProfile() async {
    if (shouldFail) throw Exception('profile failed');
    return profile;
  }
}

void main() {
  const profile = CourierProfile(
    userId: 42,
    fullName: 'Grace Hopper',
    email: 'grace@example.com',
    phoneNumber: '08000000000',
    residentialAddress: 'Lagos',
    governmentIdType: 'NIN',
    vehicleType: 'Motorcycle',
    vehicleRegistrationNumber: 'ABC-123-XY',
    driverLicenseNumber: 'DL-123',
    driverLicenseExpiryDate: '2028-06-30',
    deliveryCoverageArea: 'Lagos Mainland',
    emergencyContactName: 'Ada Hopper',
    emergencyContactRelationship: 'Sibling',
    emergencyContactPhone: '08000000001',
    verificationStatus: 'verified',
  );

  testWidgets('renders courier profile details', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CourierProfilePage(
          onLogout: () {},
          repository: _FakeCourierProfileRepository(profile),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Courier profile'), findsOneWidget);
    expect(find.text('Grace Hopper'), findsOneWidget);
    expect(find.text('grace@example.com'), findsOneWidget);
    expect(find.text('Motorcycle'), findsOneWidget);
    expect(find.text('ABC-123-XY'), findsOneWidget);
    expect(find.text('Lagos Mainland'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Ada Hopper'),
      300,
      scrollable: find.byType(Scrollable),
    );
    expect(find.text('Ada Hopper'), findsOneWidget);
    expect(find.text('Verified'), findsOneWidget);
  });

  testWidgets('renders profile error state', (tester) async {
    final repository = _FakeCourierProfileRepository(profile)..shouldFail = true;

    await tester.pumpWidget(
      MaterialApp(
        home: CourierProfilePage(
          onLogout: () {},
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('We couldn’t load your profile'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}
