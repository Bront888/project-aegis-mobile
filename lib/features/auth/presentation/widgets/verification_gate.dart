import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../core/live/live_poller.dart';
import '../../../../core/network/session_events.dart';
import '../../domain/entities/authenticated_user.dart';
import '../../domain/entities/verification_status.dart';
import '../../domain/repositories/contract_repository.dart';
import '../../domain/repositories/verification_repository.dart';
import '../pages/contract_signing_page.dart';
import '../pages/verification_review_page.dart';

/// Lets verified accounts through and holds everyone else on the review
/// screen. Patients and admins pass straight through.
///
/// Two rules keep it safe:
/// - it never signs the person out; a "pending" account just waits here;
/// - if the status cannot be read (offline, server asleep) it lets the person
///   through rather than locking them out, because the server refuses
///   unverified accounts itself with 403 and that brings them back here.
class VerificationGate extends StatefulWidget {
  const VerificationGate({
    required this.user,
    required this.repository,
    required this.onLogout,
    required this.child,
    this.contractRepository,
    this.sessionEvents,
    this.pollInterval = const Duration(seconds: 20),
    super.key,
  });

  final AuthenticatedUser user;
  final VerificationRepository repository;
  final VoidCallback onLogout;
  final Widget child;

  /// Needed only to show "Sign your contract". The screen appears only when
  /// the server itself reports `contract_signed: false`, so it never shows
  /// before the contract endpoints are live.
  final ContractRepository? contractRepository;
  final SessionEvents? sessionEvents;
  final Duration pollInterval;

  @override
  State<VerificationGate> createState() => _VerificationGateState();
}

class _VerificationGateState extends State<VerificationGate> {
  LivePoller<VerificationStatus>? _poller;
  StreamSubscription<void>? _requiredSubscription;
  bool _checking = false;
  bool _signedHere = false;

  bool get _needsCheck =>
      widget.user.role == UserRole.pharmacist ||
      widget.user.role == UserRole.courier;

  @override
  void initState() {
    super.initState();
    if (!_needsCheck) return;

    final poller = LivePoller<VerificationStatus>(
      fetch: widget.repository.getStatus,
      interval: widget.pollInterval,
    )..addListener(_onChanged);
    _poller = poller;
    poller.start();

    _requiredSubscription =
        (widget.sessionEvents ?? SessionEvents.instance)
            .onVerificationRequired
            .listen((_) => _recheck());
  }

  @override
  void dispose() {
    _requiredSubscription?.cancel();
    _poller?.dispose();
    super.dispose();
  }

  void _onChanged() {
    final poller = _poller;
    if (poller == null) return;
    // Approved: no need to keep asking.
    if (poller.data?.state == VerificationState.verified ||
        poller.data?.state == VerificationState.notApplicable) {
      poller.stop();
    }
    if (mounted) setState(() {});
  }

  /// A request was refused with 403: ask again, and start polling again if it
  /// had stopped.
  void _recheck() {
    final poller = _poller;
    if (poller == null) return;
    poller.start();
    unawaited(poller.refresh());
  }

  Future<void> _checkNow() async {
    final poller = _poller;
    if (poller == null || _checking) return;
    setState(() => _checking = true);
    try {
      await poller.refresh();
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final poller = _poller;
    if (poller == null) return widget.child;

    if (poller.isInitialLoading) {
      return const Scaffold(body: SafeArea(child: SkeletonHome()));
    }

    final status = poller.data;
    final contracts = widget.contractRepository;
    if (status != null &&
        contracts != null &&
        status.state == VerificationState.pending &&
        status.contractSigned == false &&
        !_signedHere) {
      return ContractSigningPage(
        user: widget.user,
        repository: contracts,
        onSigned: () {
          // Skip straight to the review screen without waiting for the next
          // poll; the poll then confirms it with the server.
          setState(() => _signedHere = true);
          _recheck();
        },
        onLogout: widget.onLogout,
      );
    }

    if (status != null && status.blocksWork) {
      return VerificationReviewPage(
        user: widget.user,
        status: status,
        checking: _checking,
        onCheckAgain: _checkNow,
        onLogout: widget.onLogout,
      );
    }

    return widget.child;
  }
}
