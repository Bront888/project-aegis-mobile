enum VerificationState {
  /// Application received, an admin has not decided yet.
  pending,

  /// Approved. The account can work.
  verified,

  /// Declined. [VerificationStatus.rejectionReason] says why.
  rejected,

  /// Patients and admins have no verification step.
  notApplicable;

  static VerificationState fromApi(Object? value) => switch (value) {
        'verified' => VerificationState.verified,
        'rejected' => VerificationState.rejected,
        // Anything unrecognised is treated as not yet approved, never as
        // approved.
        'pending' => VerificationState.pending,
        null => VerificationState.notApplicable,
        _ => VerificationState.pending,
      };
}

/// The verification fields of `GET /users/me` (contract update #1, with
/// `contract_signed` from update #4).
class VerificationStatus {
  const VerificationStatus({
    required this.state,
    this.rejectionReason,
    this.contractSigned,
  });

  factory VerificationStatus.fromJson(Map<String, dynamic> json) =>
      VerificationStatus(
        state: VerificationState.fromApi(json['verification_status']),
        rejectionReason: json['rejection_reason'] as String?,
        contractSigned: json['contract_signed'] as bool?,
      );

  final VerificationState state;
  final String? rejectionReason;

  /// Null until the backend ships contract signing.
  final bool? contractSigned;

  /// True when the person must wait on the review screen.
  bool get blocksWork =>
      state == VerificationState.pending || state == VerificationState.rejected;
}
