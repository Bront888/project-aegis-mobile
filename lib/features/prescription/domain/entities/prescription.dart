class Prescription {
  const Prescription({
    required this.id,
    required this.patientId,
    required this.orderId,
    required this.documentReference,
    required this.status,
    required this.submittedAt,
    this.reviewedAt,
    this.reviewedBy,
    this.reviewNotes,
  });

  final int id;
  final int patientId;
  final int orderId;
  final String documentReference;
  final String status;
  final DateTime submittedAt;
  final DateTime? reviewedAt;
  final int? reviewedBy;
  final String? reviewNotes;
}
