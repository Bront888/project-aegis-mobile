import '../entities/prescription.dart';

abstract class PrescriptionRepository {
  Future<Prescription?> getForOrder(int orderId);

  Future<Prescription> review(
    int prescriptionId,
    String status, {
    String? reviewNotes,
  });
}
