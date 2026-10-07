import '../entities/courier_delivery.dart';

abstract class CourierDeliveriesRepository {
  Future<List<CourierDelivery>> getDeliveries();

  Future<List<CourierDelivery>> getDeliveryHistory();

  Future<CourierDelivery> getDelivery(int orderId);

  Future<CourierDelivery> acceptDelivery(int orderId);

  Future<CourierDelivery> startDelivery(int orderId);

  Future<CourierDelivery> completeDelivery(int orderId);
}
