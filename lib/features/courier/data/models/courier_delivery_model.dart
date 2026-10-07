import '../../domain/entities/courier_delivery.dart';

class CourierDeliveryModel extends CourierDelivery {
  const CourierDeliveryModel({
    required super.id,
    required super.medicineName,
    required super.quantity,
    required super.status,
    super.prescriptionRequired,
    required super.assignedToCurrentCourier,
  });

  factory CourierDeliveryModel.fromJson(Map<String, dynamic> json) {
    return CourierDeliveryModel(
      id: json['id'] as int,
      medicineName: json['medicine_name'] as String,
      quantity: json['quantity'] as int,
      status: json['status'] as String,
      prescriptionRequired: json['prescription_required'] as bool? ?? false,
      assignedToCurrentCourier: json['courier_id'] != null,
    );
  }
}
