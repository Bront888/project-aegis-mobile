import 'entities/shop_entities.dart';

/// Opens the Paystack page. Kept behind an interface so the payment rules can
/// be tested without a device.
abstract class PaymentLauncher {
  /// Returns false when the page could not be opened. Implementations must
  /// refuse any address for which [PaymentSession.isTrusted] is false.
  Future<bool> open(PaymentSession session);
}
