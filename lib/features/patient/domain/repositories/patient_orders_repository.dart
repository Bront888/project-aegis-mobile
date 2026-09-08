import '../entities/patient_order.dart';

abstract class PatientOrdersRepository {
  Future<List<PatientOrder>> getMyOrders();

  Future<PatientOrder> getOrder(int orderId);
}
