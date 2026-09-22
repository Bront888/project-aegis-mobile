import '../entities/patient_prescription.dart';

abstract class PatientPrescriptionsRepository {
  Future<PatientPrescription?> getForOrder(int orderId);

  Future<PatientPrescription> submit({
    required int orderId,
    required String documentReference,
  });
}
