import '../../domain/entities/patient_prescription.dart';

class PatientPrescriptionModel extends PatientPrescription {
  const PatientPrescriptionModel({
    required super.id,
    required super.orderId,
    required super.documentReference,
    required super.status,
    super.reviewNotes,
  });

  factory PatientPrescriptionModel.fromJson(Map<String, dynamic> json) {
    return PatientPrescriptionModel(
      id: json['id'] as int,
      orderId: json['order_id'] as int,
      documentReference: json['document_reference'] as String,
      status: json['status'] as String,
      reviewNotes: json['review_notes'] as String?,
    );
  }
}
