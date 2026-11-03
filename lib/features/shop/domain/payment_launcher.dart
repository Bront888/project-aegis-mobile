import 'entities/shop_entities.dart';

/// Opens the Paystack page. Kept behind an interface because opening an
/// external page needs a plugin (url_launcher or an in-app web view) that must
/// be added on a machine with Flutter.
abstract class PaymentLauncher {
  /// Returns false when the page could not be opened. Implementations must
  /// refuse any address for which [PaymentSession.isTrusted] is false.
  Future<bool> open(PaymentSession session);
}

/// Default until a launcher is added. Honest about not being connected.
class UnconnectedPaymentLauncher implements PaymentLauncher {
  const UnconnectedPaymentLauncher();

  @override
  Future<bool> open(PaymentSession session) async => false;
}
