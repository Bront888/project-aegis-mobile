import 'package:flutter/material.dart';

import '../../features/auth/domain/entities/authenticated_user.dart';
import '../../features/patient/presentation/pages/patient_home_page.dart';
import '../../features/pharmacist/presentation/pages/pharmacist_home_page.dart';
import 'role_destination.dart';
import 'role_home_page.dart';
import 'role_route_guard.dart';

class AppRouter {
  const AppRouter._();

  static Widget authenticatedHome({
    required AuthenticatedUser user,
    required VoidCallback onLogout,
  }) {
    final route = RoleDestination.forRole(user.role);

    return switch (user.role) {
      UserRole.patient => PatientHomePage(
          user: user,
          onLogout: onLogout,
        ),
      UserRole.pharmacist => PharmacistHomePage(
          user: user,
          onLogout: onLogout,
        ),
      UserRole.courier => RoleHomePage(
          user: user,
          onLogout: onLogout,
          title: 'Courier Home',
          route: route,
        ),
      UserRole.admin => RoleHomePage(
          user: user,
          onLogout: onLogout,
          title: 'Admin Console',
          route: route,
        ),
    };
  }

  static String authorizedRoute(UserRole role) {
    return RoleRouteGuard.authorizedRoute(role);
  }

  static bool canAccessRoute({
    required UserRole role,
    required String route,
  }) {
    return RoleRouteGuard.canAccess(role: role, route: route);
  }

  static bool canAccessAuthenticated({
    required AuthenticatedUser? user,
    required String route,
  }) {
    return RoleRouteGuard.canAccessAuthenticated(user: user, route: route);
  }
}
