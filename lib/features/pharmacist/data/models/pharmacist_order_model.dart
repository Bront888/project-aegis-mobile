import '../../domain/entities/pharmacist_order.dart';

class PharmacistOrderModel extends PharmacistOrder {
  const PharmacistOrderModel({
    required super.id,
    required super.medicineName,
    required super.quantity,
    required super.status,
    super.prescriptionRequired,
  });

  factory PharmacistOrderModel.fromJson(Map<String, dynamic> json) {
    return PharmacistOrderModel(
      id: json['id'] as int,
      medicineName: json['medicine_name'] as String,
      quantity: json['quantity'] as int,
      status: json['status'] as String,
      prescriptionRequired:
          json['prescription_required'] as bool? ?? false,
    );
  }
}
