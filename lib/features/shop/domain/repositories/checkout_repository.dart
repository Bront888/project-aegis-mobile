import '../entities/shop_entities.dart';

/// Thrown with a message that is safe to show, for example "Not enough stock
/// for Amoxicillin 500 mg".
class CheckoutRejected implements Exception {
  const CheckoutRejected(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class CheckoutRepository {
  /// Creates the order. The server prices it.
  Future<CheckoutOrder> checkout({
    required int pharmacyId,
    required String deliveryAddress,
    required List<CheckoutItem> items,

    /// The town the patient chose (roadmap #8). The server refuses a town the
    /// pharmacy does not serve with a fixed message. Production requires it.
    String? deliveryTown,

    /// The town's id (contract update #10). Sent instead of [deliveryTown].
    int? deliveryTownId,
  });

  Future<CheckoutOrder> getOrder(int orderId);

  /// Starts payment. [idempotencyKey] must be new for each attempt the person
  /// makes and reused if the same attempt is retried.
  Future<PaymentSession> startPayment(
    int orderId, {
    required String idempotencyKey,
  });

  /// Cancels an order that has not been paid. A paid order cannot be
  /// cancelled here: the server refuses (409) and the person contacts support.
  Future<CheckoutOrder> cancel(int orderId);
}
