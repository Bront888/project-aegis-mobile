import '../../patient/domain/entities/patient_prescription.dart';
import '../../patient/domain/repositories/patient_prescriptions_repository.dart';

/// Pairs with [MockCheckoutRepository] so demo orders never hit the live API.
class MockPrescriptionsRepository implements PatientPrescriptionsRepository {
  final Map<int, PatientPrescription> _byOrder = {};

  @override
  Future<PatientPrescription?> getForOrder(int orderId) async =>
      _byOrder[orderId];

  @override
  Future<PatientPrescription> submit({
    required int orderId,
    required String documentReference,
  }) async {
    final p = PatientPrescription(
      id: orderId,
      orderId: orderId,
      documentReference: documentReference,
      status: 'pending',
    );
    _byOrder[orderId] = p;
    return p;
  }
}
