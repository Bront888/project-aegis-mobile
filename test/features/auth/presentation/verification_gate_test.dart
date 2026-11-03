import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/skeleton.dart';
import 'package:project_aegis_mobile/core/network/session_events.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/authenticated_user.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/verification_status.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/partner_contract.dart';
import 'package:project_aegis_mobile/features/auth/domain/repositories/contract_repository.dart';
import 'package:project_aegis_mobile/features/auth/domain/repositories/verification_repository.dart';
import 'package:project_aegis_mobile/features/auth/presentation/pages/contract_signing_page.dart';
import 'package:project_aegis_mobile/features/auth/presentation/pages/verification_review_page.dart';
import 'package:project_aegis_mobile/features/auth/presentation/widgets/verification_gate.dart';

AuthenticatedUser _user(UserRole role) => AuthenticatedUser(
      id: 7,
      fullName: 'Ada Obi',
      email: 'ada@example.com',
      phoneNumber: '08000000000',
      role: role,
      accessToken: 'token',
      tokenType: 'bearer',
    );

class _FakeVerification implements VerificationRepository {
  _FakeVerification(this.status);

  VerificationStatus status;
  Object? failure;
  Completer<void>? gate;
  int calls = 0;

  @override
  Future<VerificationStatus> getStatus() async {
    calls++;
    if (gate != null) await gate!.future;
    if (failure != null) throw failure!;
    return status;
  }
}

const _pending = VerificationStatus(state: VerificationState.pending);
const _verified = VerificationStatus(state: VerificationState.verified);

Widget _host({
  required UserRole role,
  required VerificationRepository repository,
  SessionEvents? events,
  VoidCallback? onLogout,
  ContractRepository? contracts,
}) =>
    MaterialApp(
      home: VerificationGate(
        user: _user(role),
        repository: repository,
        contractRepository: contracts,
        sessionEvents: events ?? SessionEvents(),
        onLogout: onLogout ?? () {},
        pollInterval: const Duration(seconds: 20),
        child: const Scaffold(body: Text('WORKSPACE')),
      ),
    );

void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// The review page has a pulsing dot that never settles.
Future<void> settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 20));
  await tester.pump(const Duration(milliseconds: 1000));
}

void main() {
  testWidgets('patients and admins pass straight through, with no request',
      (tester) async {
    final repository = _FakeVerification(_pending);
    await tester.pumpWidget(_host(role: UserRole.patient, repository: repository));
    await tester.pump();

    expect(find.text('WORKSPACE'), findsOneWidget);
    expect(repository.calls, 0);
  });

  testWidgets('a verified pharmacist reaches the workspace', (tester) async {
    await tester.pumpWidget(_host(
      role: UserRole.pharmacist,
      repository: _FakeVerification(_verified),
    ));
    await settle(tester);

    expect(find.text('WORKSPACE'), findsOneWidget);
  });

  testWidgets('shows a skeleton while the status loads', (tester) async {
    useTallScreen(tester);
    final repository = _FakeVerification(_pending)..gate = Completer<void>();
    await tester.pumpWidget(_host(role: UserRole.courier, repository: repository));
    await tester.pump();

    expect(find.byType(SkeletonShimmer), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('WORKSPACE'), findsNothing);

    repository.gate!.complete();
    await settle(tester);
  });

  testWidgets('a pending pharmacist is held on the review screen',
      (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(_host(
      role: UserRole.pharmacist,
      repository: _FakeVerification(_pending),
    ));
    await settle(tester);

    expect(find.byType(VerificationReviewPage), findsOneWidget);
    expect(find.text('WORKSPACE'), findsNothing);
    expect(find.textContaining('Thanks, Ada'), findsOneWidget);
  });

  testWidgets('a rejected account sees the reason and support, not a retry',
      (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(_host(
      role: UserRole.courier,
      repository: _FakeVerification(const VerificationStatus(
        state: VerificationState.rejected,
        rejectionReason: 'Licence photo is unreadable',
      )),
    ));
    await settle(tester);

    expect(find.text('We could not approve your application'), findsOneWidget);
    expect(find.text('Licence photo is unreadable'), findsOneWidget);
    expect(find.text('Contact support'), findsOneWidget);
    expect(find.text('Check now'), findsNothing);
  });

  testWidgets('the review screen lets the person log out', (tester) async {
    useTallScreen(tester);
    var loggedOut = false;
    await tester.pumpWidget(_host(
      role: UserRole.pharmacist,
      repository: _FakeVerification(_pending),
      onLogout: () => loggedOut = true,
    ));
    await settle(tester);

    await tester.tap(find.text('Log out'));
    await tester.pump();

    expect(loggedOut, isTrue);
  });

  testWidgets('approval is picked up by the poll, no tap needed',
      (tester) async {
    useTallScreen(tester);
    final repository = _FakeVerification(_pending);
    await tester.pumpWidget(_host(role: UserRole.pharmacist, repository: repository));
    await settle(tester);
    expect(find.byType(VerificationReviewPage), findsOneWidget);

    repository.status = _verified;
    await tester.pump(const Duration(seconds: 21));
    await settle(tester);

    expect(find.text('WORKSPACE'), findsOneWidget);
    expect(find.byType(VerificationReviewPage), findsNothing);
  });

  testWidgets('Check now asks again', (tester) async {
    useTallScreen(tester);
    final repository = _FakeVerification(_pending);
    await tester.pumpWidget(_host(role: UserRole.courier, repository: repository));
    await settle(tester);
    final before = repository.calls;

    repository.status = _verified;
    await tester.tap(find.text('Check now'));
    await settle(tester);

    expect(repository.calls, greaterThan(before));
    expect(find.text('WORKSPACE'), findsOneWidget);
  });

  testWidgets('when the status cannot be read the person is NOT locked out',
      (tester) async {
    final repository = _FakeVerification(_pending)..failure = Exception('offline');
    await tester.pumpWidget(_host(role: UserRole.pharmacist, repository: repository));
    await settle(tester);

    expect(find.text('WORKSPACE'), findsOneWidget);
  });

  testWidgets('a 403 from the server brings a verified user back to review',
      (tester) async {
    useTallScreen(tester);
    final events = SessionEvents();
    final repository = _FakeVerification(_verified);
    await tester.pumpWidget(_host(
      role: UserRole.pharmacist,
      repository: repository,
      events: events,
    ));
    await settle(tester);
    expect(find.text('WORKSPACE'), findsOneWidget);

    repository.status = _pending;
    events.notifyVerificationRequired();
    await settle(tester);

    expect(find.byType(VerificationReviewPage), findsOneWidget);
  });

  testWidgets('a verified account stops polling', (tester) async {
    final repository = _FakeVerification(_verified);
    await tester.pumpWidget(_host(role: UserRole.pharmacist, repository: repository));
    await settle(tester);
    final calls = repository.calls;

    await tester.pump(const Duration(seconds: 61));

    expect(repository.calls, calls);
  });

  group('contract signing', () {
    testWidgets('an unsigned pending account is asked to sign first',
        (tester) async {
      useTallScreen(tester);
      final repository = _FakeVerification(
        const VerificationStatus(
          state: VerificationState.pending,
          contractSigned: false,
        ),
      );
      await tester.pumpWidget(
        _host(
          role: UserRole.pharmacist,
          repository: repository,
          contracts: _NoContracts(),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(ContractSigningPage), findsOneWidget);
      expect(find.byType(VerificationReviewPage), findsNothing);
      expect(find.text('WORKSPACE'), findsNothing);
    });

    testWidgets('a signed or unknown contract state goes to the review screen',
        (tester) async {
      useTallScreen(tester);
      for (final signed in <bool?>[true, null]) {
        final repository = _FakeVerification(
          VerificationStatus(
            state: VerificationState.pending,
            contractSigned: signed,
          ),
        );
        await tester.pumpWidget(
          _host(
            role: UserRole.pharmacist,
            repository: repository,
            contracts: _NoContracts(),
          ),
        );
        await tester.pump();
        await settle(tester);

        expect(find.byType(VerificationReviewPage), findsOneWidget);
        expect(find.byType(ContractSigningPage), findsNothing);
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('a rejected account is never asked to sign', (tester) async {
      useTallScreen(tester);
      final repository = _FakeVerification(
        const VerificationStatus(
          state: VerificationState.rejected,
          contractSigned: false,
        ),
      );
      await tester.pumpWidget(
        _host(
          role: UserRole.pharmacist,
          repository: repository,
          contracts: _NoContracts(),
        ),
      );
      await tester.pump();
      await settle(tester);

      expect(find.byType(ContractSigningPage), findsNothing);
      expect(find.byType(VerificationReviewPage), findsOneWidget);
    });
  });
}

class _NoContracts implements ContractRepository {
  @override
  // Never completes: the gate tests only care which page is shown.
  Future<PartnerContract> getCurrent(String role) =>
      Completer<PartnerContract>().future;

  @override
  Future<ContractSignature> sign({
    required int contractId,
    required String signedName,
  }) async =>
      const ContractSignature();
}
