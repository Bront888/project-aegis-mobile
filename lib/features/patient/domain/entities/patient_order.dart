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
    this.isEmergency = false,
  });

  final int id;
  final String medicineName;
  final int quantity;
  final String status;
  final bool prescriptionRequired;

  /// Set by the server when any item is an emergency medicine. The app only
  /// reads it and never sends it.
  final bool isEmergency;
}
