import 'package:flutter/material.dart';

import '../../features/auth/domain/entities/authenticated_user.dart';

class RoleHomePage extends StatelessWidget {
  const RoleHomePage({
    required this.user,
    required this.onLogout,
    required this.title,
    required this.route,
    super.key,
  });

  final AuthenticatedUser user;
  final VoidCallback onLogout;
  final String title;
  final String route;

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
          route,
          semanticsLabel: 'Protected role destination',
        ),
      ),
    );
  }
}
