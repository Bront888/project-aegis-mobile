class CourierDelivery {
  const CourierDelivery({
    required this.id,
    required this.medicineName,
    required this.quantity,
    required this.status,
    this.prescriptionRequired = false,
    this.assignedToCurrentCourier = false,
  });

  final int id;
  final String medicineName;
  final int quantity;
  final String status;
  final bool prescriptionRequired;
  final bool assignedToCurrentCourier;
}
