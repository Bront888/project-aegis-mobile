import '../../domain/entities/pharmacy.dart';

class PharmacyModel extends Pharmacy {
  const PharmacyModel({
    required super.id,
    required super.name,
    required super.city,
    super.isOpen,
  });

  factory PharmacyModel.fromJson(Map<String, dynamic> json) {
    return PharmacyModel(
      id: json['id'] as int,
      name: json['name'] as String,
      city: json['city'] as String,
      isOpen: json['is_open'] as bool?,
    );
  }
}
