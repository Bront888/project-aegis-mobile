import 'package:flutter/material.dart';

import '../../features/auth/domain/entities/authenticated_user.dart';
import 'role_destination.dart';

class AppRouter {
  const AppRouter._();

  static Widget authenticatedHome({
    required AuthenticatedUser user,
    required VoidCallback onLogout,
  }) {
    return switch (user.role) {
      UserRole.patient => _RoleHome(
          user: user,
          onLogout: onLogout,
          title: 'Patient Home',
        ),
      UserRole.pharmacist => _RoleHome(
          user: user,
          onLogout: onLogout,
          title: 'Pharmacist Home',
        ),
      UserRole.courier => _RoleHome(
          user: user,
          onLogout: onLogout,
          title: 'Courier Home',
        ),
      UserRole.admin => _RoleHome(
          user: user,
          onLogout: onLogout,
          title: 'Admin Console',
        ),
    };
  }
}

class _RoleHome extends StatelessWidget {
  const _RoleHome({
    required this.user,
    required this.onLogout,
    required this.title,
  });

  final AuthenticatedUser user;
  final VoidCallback onLogout;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            onPressed: onLogout,
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_outlined),
          ),
        ],
      ),
      body: Center(
        child: Text(
          RoleDestination.forRole(user.role),
          semanticsLabel: 'Authenticated role destination',
        ),
      ),
    );
  }
}
