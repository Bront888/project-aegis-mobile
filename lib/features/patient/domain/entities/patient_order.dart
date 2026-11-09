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
    this.deliveryTown,
  });

  final int id;
  final String medicineName;
  final int quantity;
  final String status;
  final bool prescriptionRequired;

  /// Set by the server when any item is an emergency medicine. The app only
  /// reads it and never sends it.
  final bool isEmergency;

  /// The town the order is delivered to (roadmap #8). Null on older orders.
  final String? deliveryTown;
}
