enum OrderStatus {
  pending,
  approved,
  processing,
  readyForDelivery,
  outForDelivery,
  delivered,
  rejected,
}

class PatientOrder {
  const PatientOrder({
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
