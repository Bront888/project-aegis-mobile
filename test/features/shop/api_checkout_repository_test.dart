import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/shop/data/api_checkout_repository.dart';
import 'package:project_aegis_mobile/features/shop/data/shop_api_errors.dart';
import 'package:project_aegis_mobile/features/shop/domain/entities/shop_entities.dart';
import 'package:project_aegis_mobile/features/shop/domain/repositories/checkout_repository.dart';

import '../../support/recording_http.dart';

const _address = '12 Admiralty Way, Lekki Phase 1, Lagos';
const _items = [
  CheckoutItem(medicineId: 1, quantity: 2),
  CheckoutItem(medicineId: 5, quantity: 1),
];

Map<String, Object?> _orderJson({
  String status = 'pending',
  String review = 'not_required',
  bool paymentAllowed = true,
}) => {
  'id': 9001,
  'medicine_name': 'Medicine order',
  'quantity': 3,
  'status': status,
  'prescription_required': false,
  'delivery_address': _address,
  'items': [
    {
      'medicine_id': 1,
      'medicine_name': 'Paracetamol 500 mg',
      'unit_price_kobo': 19990,
      'quantity': 2,
    },
  ],
  'subtotal_kobo': 39980,
  'service_fee_kobo': 4000,
  'delivery_fee_kobo': 60000,
  'total_kobo': 103980,
  'prescription_review': review,
  'payment_allowed': paymentAllowed,
  'created_at': '2026-11-09T10:00:00Z',
  'updated_at': '2026-11-09T10:00:00Z',
};

ApiCheckoutRepository _repo(RecordingAdapter adapter) =>
    ApiCheckoutRepository(apiClientFor(adapter));

Future<String> _checkoutFailure(Reply reply) async {
  try {
    await _repo(
      RecordingAdapter([reply]),
    ).checkout(pharmacyId: 4, deliveryAddress: _address, items: _items);
  } on CheckoutRejected catch (error) {
    return error.message;
  }
  fail('checkout should have been refused');
}

void main() {
  group('checkout', () {
    test('sends exactly pharmacy, address and ids with quantities', () async {
      final adapter = RecordingAdapter([Reply(201, _orderJson())]);

      final order = await _repo(adapter).checkout(
        pharmacyId: 4,
        deliveryAddress: '  $_address  ',
        items: _items,
      );

      expect(adapter.last.method, 'POST');
      expect(adapter.last.path, '/orders/checkout');
      expect(adapter.bodyOf(0), {
        'pharmacy_id': 4,
        'delivery_address': _address,
        'items': [
          {'medicine_id': 1, 'quantity': 2},
          {'medicine_id': 5, 'quantity': 1},
        ],
      });
      expect(order.id, 9001);
      expect(order.totalKobo, 103980);
      expect(order.paymentAllowed, isTrue);
      expect(order.prescriptionReview, PrescriptionReview.notRequired);
    });

    test('a bad address or empty cart is refused before any request', () async {
      final adapter = RecordingAdapter([Reply(201, _orderJson())]);
      final repo = _repo(adapter);

      await expectLater(
        repo.checkout(pharmacyId: 4, deliveryAddress: 'Lekki', items: _items),
        throwsA(isA<CheckoutRejected>()),
      );
      await expectLater(
        repo.checkout(pharmacyId: 4, deliveryAddress: 'x' * 301, items: _items),
        throwsA(isA<CheckoutRejected>()),
      );
      await expectLater(
        repo.checkout(pharmacyId: 4, deliveryAddress: _address, items: []),
        throwsA(isA<CheckoutRejected>()),
      );
      expect(adapter.requests, isEmpty);
    });

    test('404 says the pharmacy is not available', () async {
      expect(
        await _checkoutFailure(
          const Reply(404, {'detail': 'Pharmacy not found'}),
        ),
        ShopMessages.pharmacyNotFound,
      );
    });

    test('400 says a medicine is not sold there', () async {
      expect(
        await _checkoutFailure(const Reply(400, {'detail': 'Item 5 not sold'})),
        ShopMessages.itemNotSold,
      );
    });

    test('409 shows the server detail as-is (stock)', () async {
      expect(
        await _checkoutFailure(
          const Reply(409, {
            'detail': 'Not enough stock for Amoxicillin 500 mg',
          }),
        ),
        'Not enough stock for Amoxicillin 500 mg',
      );
    });

    test('422 with a sentence shows it as-is (minimum order)', () async {
      expect(
        await _checkoutFailure(
          const Reply(422, {
            'detail': 'Minimum order is 2,000.00 naira before fees',
          }),
        ),
        'Minimum order is 2,000.00 naira before fees',
      );
    });

    test('422 field errors get our own plain text', () async {
      expect(
        await _checkoutFailure(
          const Reply(422, {
            'detail': [
              {
                'loc': ['body', 'delivery_address'],
                'msg': 'String should have at least 10 characters',
                'type': 'string_too_short',
              },
            ],
          }),
        ),
        ShopMessages.checkOrder,
      );
    });

    test('429 explains the unpaid-orders limit in our words', () async {
      expect(
        await _checkoutFailure(
          const Reply(429, {'detail': 'Too many open unpaid orders'}),
        ),
        ShopMessages.tooManyUnpaidOrders,
      );
    });

    test('5xx and offline get our own text', () async {
      expect(
        await _checkoutFailure(const Reply(503, {'detail': 'down'})),
        ShopMessages.unavailable,
      );

      try {
        await _repo(
          RecordingAdapter([], offline: true),
        ).checkout(pharmacyId: 4, deliveryAddress: _address, items: _items);
        fail('should fail');
      } on CheckoutRejected catch (error) {
        expect(error.message, ShopMessages.offline);
      }
    });
  });

  group('startPayment', () {
    test('sends only the idempotency key, never an amount', () async {
      final adapter = RecordingAdapter([
        const Reply(201, {'id': 1, 'order_id': 9001, 'status': 'pending'}),
        const Reply(200, {
          'authorization_url': 'https://checkout.paystack.com/abc123',
          'access_code': 'abc123',
        }),
      ]);

      final session = await _repo(
        adapter,
      ).startPayment(9001, idempotencyKey: 'order-9001-1a2b3c4d');

      expect(adapter.requests[0].path, '/payments/orders/9001');
      expect(adapter.bodyOf(0), {'idempotency_key': 'order-9001-1a2b3c4d'});
      expect(adapter.requests[1].path, '/payments/orders/9001/initialize');
      expect(adapter.requests[1].data, isNull);
      expect(session.authorizationUrl.host, 'checkout.paystack.com');
    });

    test('the same attempt reuses its key on retry', () async {
      final adapter = RecordingAdapter([
        const Reply(201, {'id': 1}),
        const Reply(200, {
          'authorization_url': 'https://checkout.paystack.com/abc123',
        }),
      ]);
      final repo = _repo(adapter);

      await repo.startPayment(9001, idempotencyKey: 'order-9001-same');
      await repo.startPayment(9001, idempotencyKey: 'order-9001-same');

      expect(adapter.bodyOf(0), {'idempotency_key': 'order-9001-same'});
      expect(adapter.bodyOf(2), {'idempotency_key': 'order-9001-same'});
    });

    test('a non-Paystack or non-https page is refused', () async {
      for (final address in [
        'https://pay.evil.example/abc',
        'http://checkout.paystack.com/abc',
        'https://user:pw@checkout.paystack.com/abc',
      ]) {
        final adapter = RecordingAdapter([
          const Reply(201, {'id': 1}),
          Reply(200, {'authorization_url': address}),
        ]);
        await expectLater(
          _repo(adapter).startPayment(9001, idempotencyKey: 'k'),
          throwsA(
            isA<CheckoutRejected>().having(
              (e) => e.message,
              'message',
              ShopMessages.untrustedPaymentPage,
            ),
          ),
          reason: address,
        );
      }
    });

    test(
      '409 review required and 409 cannot be paid show the server text',
      () async {
        for (final detail in [
          'Prescription review required',
          'This order can no longer be paid',
        ]) {
          final adapter = RecordingAdapter([
            Reply(409, {'detail': detail}),
          ]);
          await expectLater(
            _repo(adapter).startPayment(9001, idempotencyKey: 'k'),
            throwsA(
              isA<CheckoutRejected>().having(
                (e) => e.message,
                'message',
                detail,
              ),
            ),
          );
          expect(adapter.requests, hasLength(1));
        }
      },
    );

    test('400 (amount mismatch) and 429 use our own text', () async {
      await expectLater(
        _repo(
          RecordingAdapter([
            const Reply(400, {'detail': 'Amount mismatch'}),
          ]),
        ).startPayment(9001, idempotencyKey: 'k'),
        throwsA(
          isA<CheckoutRejected>().having(
            (e) => e.message,
            'message',
            ShopMessages.paymentNotStarted,
          ),
        ),
      );
      await expectLater(
        _repo(
          RecordingAdapter([
            const Reply(429, {'detail': 'slow down'}),
          ]),
        ).startPayment(9001, idempotencyKey: 'k'),
        throwsA(
          isA<CheckoutRejected>().having(
            (e) => e.message,
            'message',
            ShopMessages.tooManyAttempts,
          ),
        ),
      );
    });
  });

  group('cancel', () {
    test('posts exactly {"status":"rejected"} to the transition', () async {
      final adapter = RecordingAdapter([
        Reply(200, _orderJson(status: 'rejected', paymentAllowed: false)),
      ]);

      final order = await _repo(adapter).cancel(9001);

      expect(adapter.last.method, 'POST');
      expect(adapter.last.path, '/orders/9001/transition');
      expect(adapter.bodyOf(0), {'status': 'rejected'});
      expect(order.status, 'rejected');
      expect(order.paymentAllowed, isFalse);
    });

    test('a paid order (409) shows the server text', () async {
      await expectLater(
        _repo(
          RecordingAdapter([
            const Reply(409, {
              'detail': 'Paid orders cannot be cancelled. Contact support.',
            }),
          ]),
        ).cancel(9001),
        throwsA(
          isA<CheckoutRejected>().having(
            (e) => e.message,
            'message',
            'Paid orders cannot be cancelled. Contact support.',
          ),
        ),
      );
    });
  });

  test('getOrder reads the patient order view', () async {
    final adapter = RecordingAdapter([
      Reply(200, _orderJson(review: 'pending', paymentAllowed: false)),
    ]);

    final order = await _repo(adapter).getOrder(9001);

    expect(adapter.last.path, '/orders/9001');
    expect(order.isWaitingForReview, isTrue);
    expect(order.paymentAllowed, isFalse);
  });
}
