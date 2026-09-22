import 'package:flutter/material.dart';

import '../core/storage/secure_storage.dart';
import '../features/auth/domain/entities/authenticated_user.dart';
import '../features/guest/presentation/pages/guest_entry_page.dart';
import '../features/patient/domain/repositories/patient_care_repository.dart';
import '../features/patient/domain/repositories/patient_orders_repository.dart';
import 'router/app.router.dart';
import 'theme/app_theme.dart';

class AuthGate extends StatefulWidget {
  AuthGate({
    super.key,
    SecureStorage? secureStorage,
    this.patientOrdersRepository,
    this.patientCareRepository,
  }) : secureStorage = secureStorage ?? SecureStorage();

  final SecureStorage secureStorage;
  final PatientOrdersRepository? patientOrdersRepository;
  final PatientCareRepository? patientCareRepository;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  AuthenticatedUser? _user;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final user = await widget.secureStorage.readSession();
    if (!mounted) return;
    setState(() {
      _user = user;
      _isLoading = false;
    });
  }

  Future<void> _onAuthenticated() async {
    final user = await widget.secureStorage.readSession();
    if (!mounted) return;
    if (user != null) setState(() => _user = user);
  }

  Future<void> _logout() async {
    await widget.secureStorage.clearSession();
    if (!mounted) return;
    setState(() => _user = null);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const _SessionLoadingPage();
    if (_user == null) return GuestEntryPage(onAuthenticated: _onAuthenticated);

    return AppRouter.authenticatedHome(
      user: _user!,
      onLogout: _logout,
      patientOrdersRepository: widget.patientOrdersRepository,
      patientCareRepository: widget.patientCareRepository,
    );
  }
}

class _SessionLoadingPage extends StatelessWidget {
  const _SessionLoadingPage();

  @override
  Widget build(BuildContext context) => const Scaffold(
        body: Center(
          child: CircularProgressIndicator(
            color: AppTheme.osbrontBlue,
            semanticsLabel: 'Restoring session',
          ),
        ),
      );
}
