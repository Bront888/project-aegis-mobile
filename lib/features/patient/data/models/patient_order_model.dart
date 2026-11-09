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
  });

  factory PatientOrderModel.fromJson(Map<String, dynamic> json) {
    return PatientOrderModel(
      id: json['id'] as int,
      medicineName: json['medicine_name'] as String,
      quantity: json['quantity'] as int,
      status: json['status'] as String,
      prescriptionRequired: json['prescription_required'] as bool? ?? false,
      isEmergency: json['is_emergency'] == true,
      deliveryTown: json['delivery_town'] as String?,
    );
  }
}
