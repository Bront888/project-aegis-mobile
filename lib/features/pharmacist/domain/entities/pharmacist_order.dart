class PharmacistOrder {
  const PharmacistOrder({
    required this.id,
    required this.medicineName,
    required this.quantity,
    required this.status,
    this.prescriptionRequired = false,
  });

  final int id;
  final String medicineName;
  final int quantity;
  final String status;
  final bool prescriptionRequired;
}
