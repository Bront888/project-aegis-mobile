import '../entities/pharmacist_order.dart';

abstract class PharmacistOrdersRepository {
  Future<List<PharmacistOrder>> getOrders();

  Future<PharmacistOrder> getOrder(int orderId);

  Future<PharmacistOrder> reviewOrder(int orderId, String status);

  Future<PharmacistOrder> markReady(int orderId);
}
