import '../../domain/entities/prescription.dart';

class PrescriptionModel extends Prescription {
  const PrescriptionModel({
    required super.id,
    required super.patientId,
    required super.orderId,
    required super.documentReference,
    required super.status,
    required super.submittedAt,
    super.reviewedAt,
    super.reviewedBy,
    super.reviewNotes,
  });

  factory PrescriptionModel.fromJson(Map<String, dynamic> json) {
    return PrescriptionModel(
      id: json['id'] as int,
      patientId: json['patient_id'] as int,
      orderId: json['order_id'] as int,
      documentReference: json['document_reference'] as String,
      status: json['status'] as String,
      submittedAt: DateTime.parse(json['submitted_at'] as String),
      reviewedAt: json['reviewed_at'] == null
          ? null
          : DateTime.parse(json['reviewed_at'] as String),
      reviewedBy: json['reviewed_by'] as int?,
      reviewNotes: json['review_notes'] as String?,
    );
  }
}
