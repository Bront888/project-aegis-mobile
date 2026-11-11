import 'dart:async';

import 'package:flutter/material.dart';

import '../core/network/api_client.dart';
import '../core/network/session_events.dart';
import '../core/storage/secure_storage.dart';
import '../features/auth/domain/entities/authenticated_user.dart';
import '../features/auth/data/repositories/contract_repository_impl.dart';
import '../features/auth/data/repositories/verification_repository_impl.dart';
import '../features/auth/domain/repositories/contract_repository.dart';
import '../features/auth/domain/repositories/verification_repository.dart';
import '../features/auth/presentation/widgets/verification_gate.dart';
import '../features/guest/presentation/pages/guest_entry_page.dart';
import '../features/patient/domain/repositories/patient_care_repository.dart';
import '../features/patient/domain/repositories/patient_orders_repository.dart';
import 'router/app.router.dart';
import 'presentation/widgets/launch_splash.dart';

class AuthGate extends StatefulWidget {
  AuthGate({
    super.key,
    SecureStorage? secureStorage,
    SessionEvents? sessionEvents,
    this.patientOrdersRepository,
    this.patientCareRepository,
    this.verificationRepository,
    this.contractRepository,
    this.splashMinimum = Duration.zero,
  })  : secureStorage = secureStorage ?? SecureStorage(),
        sessionEvents = sessionEvents ?? SessionEvents.instance;

  final SecureStorage secureStorage;
  final SessionEvents sessionEvents;
  final PatientOrdersRepository? patientOrdersRepository;
  final PatientCareRepository? patientCareRepository;

  /// Reads `verification_status` for pharmacists and couriers.
  final VerificationRepository? verificationRepository;
  final ContractRepository? contractRepository;

  /// Shortest time the branded splash stays up, so a fast session read does
  /// not make it flash. The app passes a real value; tests leave it at zero.
  final Duration splashMinimum;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  AuthenticatedUser? _user;
  bool _isLoading = true;
  bool _sessionExpired = false;
  StreamSubscription<void>? _expirySubscription;

  @override
  void initState() {
    super.initState();
    _expirySubscription =
        widget.sessionEvents.onSessionExpired.listen((_) => _expireSession());
    _restoreSession();
  }

  @override
  void dispose() {
    _expirySubscription?.cancel();
    super.dispose();
  }

  Future<void> _restoreSession() async {
    final started = DateTime.now();
    final user = await widget.secureStorage.readSession();
    final wait = widget.splashMinimum - DateTime.now().difference(started);
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    if (!mounted) return;
    setState(() {
      _user = user;
      _isLoading = false;
    });
  }

  Future<void> _onAuthenticated() async {
    final user = await widget.secureStorage.readSession();
    if (!mounted) return;
    if (user != null) {
      setState(() {
        _user = user;
        _sessionExpired = false;
      });
    }
  }

  /// Returns to the first route so no screen from the old session stays on
  /// top of the sign-in flow.
  void _returnToRoot() {
    Navigator.of(context).popUntil((route) => route.isFirst);
  }

  Future<void> _logout() async {
    await widget.secureStorage.clearSession();
    if (!mounted) return;
    _returnToRoot();
    setState(() {
      _user = null;
      _sessionExpired = false;
    });
  }

  Future<void> _expireSession() async {
    if (!mounted || _user == null) return;
    await widget.secureStorage.clearSession();
    if (!mounted) return;
    _returnToRoot();
    setState(() {
      _user = null;
      _sessionExpired = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const _SessionLoadingPage();
    if (_user == null) {
      return GuestEntryPage(
        onAuthenticated: _onAuthenticated,
        sessionExpired: _sessionExpired,
      );
    }

    final user = _user!;
    final home = AppRouter.authenticatedHome(
      user: user,
      onLogout: _logout,
      patientOrdersRepository: widget.patientOrdersRepository,
      patientCareRepository: widget.patientCareRepository,
    );

    // Patients and admins have no verification step.
    if (user.role != UserRole.pharmacist && user.role != UserRole.courier) {
      return home;
    }

    return VerificationGate(
      // A new account must not inherit the previous one's gate state.
      key: ValueKey('verification-${user.id}'),
      user: user,
      repository: _verification,
      contractRepository: _contracts,
      onLogout: _logout,
      sessionEvents: widget.sessionEvents,
      child: home,
    );
  }

  late final ContractRepository _contracts =
      widget.contractRepository ?? ContractRepositoryImpl(ApiClient());
  late final VerificationRepository _verification =
      widget.verificationRepository ?? VerificationRepositoryImpl(ApiClient());
}

class _SessionLoadingPage extends StatelessWidget {
  const _SessionLoadingPage();

  @override
  Widget build(BuildContext context) => const LaunchSplash();
}
