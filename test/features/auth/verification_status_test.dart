import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/auth/domain/entities/verification_status.dart';

void main() {
  group('VerificationStatus.fromJson', () {
    test('reads each state', () {
      expect(
        VerificationStatus.fromJson({'verification_status': 'pending'}).state,
        VerificationState.pending,
      );
      expect(
        VerificationStatus.fromJson({'verification_status': 'verified'}).state,
        VerificationState.verified,
      );
      expect(
        VerificationStatus.fromJson({'verification_status': 'rejected'}).state,
        VerificationState.rejected,
      );
    });

    test('null means a patient or admin, who are never blocked', () {
      final status = VerificationStatus.fromJson({'verification_status': null});
      expect(status.state, VerificationState.notApplicable);
      expect(status.blocksWork, isFalse);
    });

    test('a missing field is also not blocking (older backend)', () {
      expect(VerificationStatus.fromJson({}).blocksWork, isFalse);
    });

    test('an unrecognised value is held as pending, never approved', () {
      final status = VerificationStatus.fromJson(
        {'verification_status': 'something_new'},
      );
      expect(status.state, VerificationState.pending);
      expect(status.blocksWork, isTrue);
    });

    test('pending and rejected block work, verified does not', () {
      expect(
        const VerificationStatus(state: VerificationState.pending).blocksWork,
        isTrue,
      );
      expect(
        const VerificationStatus(state: VerificationState.rejected).blocksWork,
        isTrue,
      );
      expect(
        const VerificationStatus(state: VerificationState.verified).blocksWork,
        isFalse,
      );
    });

    test('carries the rejection reason and the contract flag', () {
      final status = VerificationStatus.fromJson({
        'verification_status': 'rejected',
        'rejection_reason': 'Licence photo is unreadable',
        'contract_signed': false,
      });
      expect(status.rejectionReason, 'Licence photo is unreadable');
      expect(status.contractSigned, isFalse);
    });
  });
}
