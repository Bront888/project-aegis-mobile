class PatientPrescription {
  const PatientPrescription({
    required this.id,
    required this.orderId,
    required this.documentReference,
    required this.status,
    this.reviewNotes,
  });

  final int id;
  final int orderId;
  final String documentReference;
  final String status;
  final String? reviewNotes;
}
