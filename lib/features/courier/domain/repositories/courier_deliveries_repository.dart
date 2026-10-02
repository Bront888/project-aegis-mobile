import '../entities/courier_delivery.dart';

abstract class CourierDeliveriesRepository {
  Future<List<CourierDelivery>> getDeliveries();

  Future<CourierDelivery> getDelivery(int orderId);
}
