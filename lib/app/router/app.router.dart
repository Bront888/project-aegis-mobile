import 'package:flutter/material.dart';

import '../../features/auth/domain/entities/authenticated_user.dart';
import '../../features/pharmacist/domain/repositories/pharmacist_orders_repository.dart';
import '../presentation/pages/authenticated_shell.dart';
import 'role_route_guard.dart';

class AppRouter {
  const AppRouter._();

  static Widget authenticatedHome({
    required AuthenticatedUser user,
    required VoidCallback onLogout,
    PharmacistOrdersRepository? pharmacistOrdersRepository,
  }) {
    return AuthenticatedShell(
      user: user,
      onLogout: onLogout,
      pharmacistOrdersRepository: pharmacistOrdersRepository,
    );
  }

  static String authorizedRoute(UserRole role) {
    return RoleRouteGuard.authorizedRoute(role);
  }

  static bool canAccessRoute({required UserRole role, required String route}) {
    return RoleRouteGuard.canAccess(role: role, route: route);
  }

  static bool canAccessAuthenticated({required AuthenticatedUser? user, required String route}) {
    return RoleRouteGuard.canAccessAuthenticated(user: user, route: route);
  }
}
