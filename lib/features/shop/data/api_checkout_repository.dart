import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../domain/entities/shop_entities.dart';
import '../domain/repositories/checkout_repository.dart';
import 'shop_api_errors.dart';

/// Live checkout, payment start and cancel (contract update #5).
///
/// What is sent: the pharmacy id, the delivery address and medicine ids with
/// quantities for checkout; only an idempotency key to start a payment; only
/// `{"status":"rejected"}` to cancel. Never a price, a fee, a total or an
/// amount: the server prices every order. Nothing about the order (address,
/// items, payment address, idempotency key) is logged.
class ApiCheckoutRepository implements CheckoutRepository {
  ApiCheckoutRepository(this._apiClient);

  final ApiClient _apiClient;

  /// Server limits.
  static const minAddressLength = 10;
  static const maxAddressLength = 300;
  static const maxLines = 30;
  static const maxQuantityPerLine = 20;

  /// The exact checkout body: no price, no fee, no total.
  static Map<String, Object> checkoutBody({
    required int pharmacyId,
    required String deliveryAddress,
    required List<CheckoutItem> items,
  }) => {
    'pharmacy_id': pharmacyId,
    'delivery_address': deliveryAddress.trim(),
    'items': [for (final item in items) item.toJson()],
  };

  /// [deliveryTown] (roadmap #8) is accepted but not sent yet: the live
  /// CheckoutRequest in openapi.json (contract update #5) has no
  /// `delivery_town`, and town coverage is not live. Send it once the server
  /// declares it.
  @override
  Future<CheckoutOrder> checkout({
    required int pharmacyId,
    required String deliveryAddress,
    required List<CheckoutItem> items,
    String? deliveryTown,
  }) async {
    final address = deliveryAddress.trim();
    if (items.isEmpty) {
      throw const CheckoutRejected('Your cart is empty.');
    }
    if (address.length < minAddressLength ||
        address.length > maxAddressLength) {
      throw const CheckoutRejected(
        'Give a full delivery address (10 to 300 characters).',
      );
    }
    try {
      final response = await _apiClient.dio.post<Object?>(
        '/orders/checkout',
        data: checkoutBody(
          pharmacyId: pharmacyId,
          deliveryAddress: address,
          items: items,
        ),
      );
      return _order(response.data);
    } on DioException catch (error) {
      throw CheckoutRejected(
        shopErrorMessage(
          error,
          on400: ShopMessages.itemNotSold,
          on404: ShopMessages.pharmacyNotFound,
          on429: ShopMessages.tooManyUnpaidOrders,
        ),
      );
    }
  }

  @override
  Future<CheckoutOrder> getOrder(int orderId) async {
    final response = await _apiClient.dio.get<Object?>('/orders/$orderId');
    return _order(response.data);
  }

  /// Creates (or, for a retried attempt, finds again) the payment with
  /// [idempotencyKey], then asks for the Paystack page. Only an https
  /// paystack.com address is ever returned.
  @override
  Future<PaymentSession> startPayment(
    int orderId, {
    required String idempotencyKey,
  }) async {
    try {
      await _apiClient.dio.post<Object?>(
        '/payments/orders/$orderId',
        data: {'idempotency_key': idempotencyKey},
      );
      final response = await _apiClient.dio.post<Object?>(
        '/payments/orders/$orderId/initialize',
      );
      final data = response.data;
      final address = data is Map ? data['authorization_url'] : null;
      final url = address is String ? Uri.tryParse(address) : null;
      if (url == null || !PaymentSession.isTrusted(url)) {
        throw const CheckoutRejected(ShopMessages.untrustedPaymentPage);
      }
      return PaymentSession(url);
    } on DioException catch (error) {
      throw CheckoutRejected(
        shopErrorMessage(
          error,
          on400: ShopMessages.paymentNotStarted,
          on404: ShopMessages.orderNotFound,
          on422: ShopMessages.paymentNotStarted,
        ),
      );
    }
  }

  @override
  Future<CheckoutOrder> cancel(int orderId) async {
    try {
      final response = await _apiClient.dio.post<Object?>(
        '/orders/$orderId/transition',
        data: const {'status': 'rejected'},
      );
      return _order(response.data);
    } on DioException catch (error) {
      throw CheckoutRejected(
        shopErrorMessage(error, on404: ShopMessages.orderNotFound),
      );
    }
  }

  static CheckoutOrder _order(Object? data) {
    if (data is! Map) throw const FormatException('Unexpected order reply');
    return CheckoutOrder.fromJson(Map<String, dynamic>.from(data));
  }
}
