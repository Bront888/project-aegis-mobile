import 'package:flutter/material.dart';

import '../../features/auth/domain/entities/authenticated_user.dart';
import '../../features/patient/domain/repositories/patient_care_repository.dart';
import '../../features/patient/domain/repositories/patient_orders_repository.dart';
import '../../features/pharmacist/domain/repositories/payout_account_repository.dart';
import '../../features/pharmacist/domain/repositories/pharmacist_inventory_repository.dart';
import '../../features/pharmacist/domain/repositories/pharmacist_orders_repository.dart';
import '../../features/pharmacist/domain/repositories/pharmacist_stats_repository.dart';
import '../../features/shop/presentation/shop_dependencies.dart';
import '../presentation/pages/authenticated_shell.dart';
import 'role_route_guard.dart';
import '../../features/courier/domain/entities/courier_balance.dart';
import '../../features/courier/domain/repositories/courier_jobs_repository.dart';
import '../../features/courier/domain/repositories/courier_stats_repository.dart';

class AppRouter {
  const AppRouter._();

  static Widget authenticatedHome({
    required AuthenticatedUser user,
    required VoidCallback onLogout,
    PatientOrdersRepository? patientOrdersRepository,
    PatientCareRepository? patientCareRepository,
    PharmacistOrdersRepository? pharmacistOrdersRepository,
    PharmacistStatsRepository? pharmacistStatsRepository,
    PharmacistInventoryRepository? pharmacistInventoryRepository,
    PayoutAccountRepository? payoutAccountRepository,
    CourierStatsRepository? courierStatsRepository,
    CourierJobsRepository? courierJobsRepository,
    CourierBalanceRepository? courierBalanceRepository,
    ShopDependencies? shopDependencies,
    Widget? adminVerificationPage,
  }) {
    return AuthenticatedShell(
      user: user,
      onLogout: onLogout,
      patientOrdersRepository: patientOrdersRepository,
      patientCareRepository: patientCareRepository,
      pharmacistOrdersRepository: pharmacistOrdersRepository,
      pharmacistStatsRepository: pharmacistStatsRepository,
      pharmacistInventoryRepository: pharmacistInventoryRepository,
      payoutAccountRepository: payoutAccountRepository,
      courierStatsRepository: courierStatsRepository,
      courierJobsRepository: courierJobsRepository,
      courierBalanceRepository: courierBalanceRepository,
      shopDependencies: shopDependencies,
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