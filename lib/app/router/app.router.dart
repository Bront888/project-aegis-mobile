import 'package:flutter/material.dart';

import '../../features/auth/domain/entities/authenticated_user.dart';
import '../../features/courier/domain/repositories/courier_deliveries_repository.dart';
import '../../features/courier/domain/repositories/courier_profile_repository.dart';
import '../../features/courier/domain/repositories/courier_earnings_repository.dart';
import '../../features/patient/domain/repositories/patient_care_repository.dart';
import '../../features/patient/domain/repositories/patient_orders_repository.dart';
import '../../features/pharmacist/domain/repositories/pharmacist_orders_repository.dart';
import '../presentation/pages/authenticated_shell.dart';
import 'role_route_guard.dart';

class AppRouter {
  const AppRouter._();

  static Widget authenticatedHome({
    required AuthenticatedUser user,
    required VoidCallback onLogout,
    PatientOrdersRepository? patientOrdersRepository,
    PatientCareRepository? patientCareRepository,
    PharmacistOrdersRepository? pharmacistOrdersRepository,
    CourierDeliveriesRepository? courierDeliveriesRepository,
    CourierProfileRepository? courierProfileRepository,
    CourierEarningsRepository? courierEarningsRepository,
    Widget? adminVerificationPage,
  }) {
    return AuthenticatedShell(
      user: user,
      onLogout: onLogout,
      patientOrdersRepository: patientOrdersRepository,
      patientCareRepository: patientCareRepository,
      pharmacistOrdersRepository: pharmacistOrdersRepository,
      courierDeliveriesRepository: courierDeliveriesRepository,
      courierProfileRepository: courierProfileRepository,
      courierEarningsRepository: courierEarningsRepository,
      adminVerificationPage: adminVerificationPage,
    );
  }

  static String authorizedRoute(UserRole role) {
    return RoleRouteGuard.authorizedRoute(role);
  }

  static bool canAccessRoute({required UserRole role, required String route}) {
    return RoleRouteGuard.canAccess(role: role, route: route);
  }

  static bool canAccessAuthenticated({
    required AuthenticatedUser? user,
    required String route,
  }) {
    return RoleRouteGuard.canAccessAuthenticated(user: user, route: route);
  }
}