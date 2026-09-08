import '../entities/patient_order.dart';

abstract class PatientOrderRepository {
  Future<PatientOrder> createOrder({
    required String medicineName,
    required int quantity,
    required int pharmacyId,
  });
}
