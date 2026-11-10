import '../../domain/entities/patient_order.dart';

class PatientOrderModel extends PatientOrder {
  const PatientOrderModel({
    required super.id,
    required super.medicineName,
    required super.quantity,
    required super.status,
    super.prescriptionRequired,
    super.isEmergency,
    super.deliveryTown,
    super.deliveryCode,
    super.deliveryFailedReason,
  });

  /// Only a plain 4-digit string counts as a code.
  static String? _code(Object? value) =>
      value is String && RegExp(r'^\d{4}$').hasMatch(value) ? value : null;

  factory PatientOrderModel.fromJson(Map<String, dynamic> json) {
    return PatientOrderModel(
      id: json['id'] as int,
      medicineName: json['medicine_name'] as String,
      quantity: json['quantity'] as int,
      status: json['status'] as String,
      prescriptionRequired: json['prescription_required'] as bool? ?? false,
      isEmergency: json['is_emergency'] == true,
      deliveryTown: json['delivery_town'] as String?,
      deliveryCode: _code(json['delivery_code']),
      deliveryFailedReason: json['delivery_failed_reason'] as String?,
    );
  }
}
