import 'package:url_launcher/url_launcher.dart';

import '../domain/entities/shop_entities.dart';
import '../domain/payment_launcher.dart';

/// Opens a URL in the given mode. The system implementation is `launchUrl`.
typedef LaunchExternalUrl = Future<bool> Function(Uri url, LaunchMode mode);

Future<bool> launchWithSystem(Uri url, LaunchMode mode) =>
    launchUrl(url, mode: mode);

/// Opens Paystack in the system browser, never an in-app web view, so card
/// details never pass through the app.
///
/// The address is checked again here, whatever the caller already checked:
/// https, `paystack.com` or a subdomain, no credentials, the default port.
/// The address is never logged or shown.
class UrlPaymentLauncher implements PaymentLauncher {
  const UrlPaymentLauncher({this.launch = launchWithSystem});

  final LaunchExternalUrl launch;

  @override
  Future<bool> open(PaymentSession session) async {
    final url = session.authorizationUrl;
    if (!PaymentSession.isTrusted(url)) return false;
    try {
      return await launch(url, LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
