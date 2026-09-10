import '../entities/pharmacist_order.dart';

abstract class PharmacistOrdersRepository {
  Future<List<PharmacistOrder>> getOrders();
}
