import 'package:dio/dio.dart';

/// Plain messages for failed shop calls (contract update #5).
///
/// For 409 and 422 the server's own `detail` is shown as-is when it is a
/// sentence (for example "Minimum order is 2,000.00 naira before fees").
/// Field validation errors (a list) and every other status get our own text.
/// Nothing about the request (address, items, payment address, idempotency
/// key) is ever logged or put in a message.
class ShopMessages {
  const ShopMessages._();

  static const offline =
      'You seem to be offline. Check your connection and try again.';
  static const unavailable =
      'The service is temporarily unavailable. Please try again.';
  static const generic = 'Something went wrong. Please try again.';
  static const tooManyAttempts =
      'Too many attempts. Please wait a moment and try again.';
  static const tooManyUnpaidOrders =
      'You have too many unpaid orders. Pay for or cancel one, then try again.';
  static const pharmacyNotFound =
      'This pharmacy is not available right now. Please choose another one.';
  static const itemNotSold =
      'One of these medicines is no longer sold by this pharmacy. '
      'Please update your cart.';
  static const checkOrder = 'Please check your order and try again.';
  static const orderNotFound = 'We could not find this order.';
  static const paymentNotStarted =
      'Payment could not be started. Please try again.';
  static const untrustedPaymentPage =
      'We could not verify the payment page. Please try again.';
}

/// The server's `detail` when it is a non-empty sentence, else null.
String? serverDetail(DioException error) {
  final data = error.response?.data;
  if (data is Map) {
    final detail = data['detail'];
    if (detail is String && detail.trim().isNotEmpty) return detail.trim();
  }
  return null;
}

bool isOffline(DioException error) => switch (error.type) {
  DioExceptionType.connectionError ||
  DioExceptionType.connectionTimeout ||
  DioExceptionType.receiveTimeout ||
  DioExceptionType.sendTimeout => true,
  _ => false,
};

/// Maps [error] to a message a person can act on.
///
/// [on400], [on404] and [on429] give the text for those statuses on this
/// call; 409 and 422 use the server's sentence, falling back to [on422].
String shopErrorMessage(
  DioException error, {
  String on400 = ShopMessages.generic,
  String on404 = ShopMessages.generic,
  String on422 = ShopMessages.checkOrder,
  String on429 = ShopMessages.tooManyAttempts,
}) {
  if (isOffline(error)) return ShopMessages.offline;
  final status = error.response?.statusCode;
  return switch (status) {
    400 => on400,
    404 => on404,
    409 => serverDetail(error) ?? ShopMessages.generic,
    422 => serverDetail(error) ?? on422,
    429 => on429,
    final int s when s >= 500 => ShopMessages.unavailable,
    _ => ShopMessages.generic,
  };
}
