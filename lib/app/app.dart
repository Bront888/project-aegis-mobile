import 'package:flutter/material.dart';

import '../core/storage/secure_storage.dart';
import '../features/auth/domain/entities/authenticated_user.dart';
import '../features/guest/presentation/pages/guest_entry_page.dart';
import '../features/auth/presentation/pages/login_role_page.dart';
import 'router/app.router.dart';
import 'theme/app_theme.dart';

class AegisApp extends StatelessWidget {
  const AegisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OSBRONT',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final SecureStorage _secureStorage = SecureStorage();

  AuthenticatedUser? _user;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final user = await _secureStorage.readSession();

    if (!mounted) return;

    setState(() {
      _user = user;
      _isLoading = false;
    });
  }

  Future<void> _logout() async {
    await _secureStorage.clearSession();

    if (!mounted) return;

    setState(() {
      _user = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const _SessionLoadingPage();
    }

    if (_user == null) {
      return const GuestEntryPage();
    }

    return AppRouter.authenticatedHome(
      user: _user!,
      onLogout: _logout,
    );
  }
}

class _SessionLoadingPage extends StatelessWidget {
  const _SessionLoadingPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(
          color: AppTheme.osbrontBlue,
          semanticsLabel: 'Restoring session',
        ),
      ),
    );
  }
}
