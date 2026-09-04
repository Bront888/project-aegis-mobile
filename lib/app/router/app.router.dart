import 'package:flutter/material.dart';

import '../../features/auth/domain/entities/authenticated_user.dart';
import 'role_destination.dart';
import 'role_home_page.dart';

class AppRouter {
  const AppRouter._();

  static Widget authenticatedHome({
    required AuthenticatedUser user,
    required VoidCallback onLogout,
  }) {
    final route = RoleDestination.forRole(user.role);

    return switch (user.role) {
      UserRole.patient => RoleHomePage(
          user: user,
          onLogout: onLogout,
          title: 'Patient Home',
          route: route,
        ),
      UserRole.pharmacist => RoleHomePage(
          user: user,
          onLogout: onLogout,
          title: 'Pharmacist Home',
          route: route,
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
}
