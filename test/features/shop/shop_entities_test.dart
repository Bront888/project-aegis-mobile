import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/shop/domain/entities/shop_entities.dart';

void main() {
  group('CatalogMedicine', () {
    test('an unknown prescription flag is treated as prescription only', () {
      final medicine = CatalogMedicine.fromJson({'id': 1, 'name': 'Mystery'});
      expect(medicine.requiresPrescription, isTrue);
    });

    test('title includes the strength when there is one', () {
      expect(
        CatalogMedicine.fromJson({
          'id': 1,
          'name': 'Paracetamol',
          'strength': '500 mg',
          'requires_prescription': false,
        }).title,
        'Paracetamol 500 mg',
      );
    });
  });

  group('CheckoutOrder', () {
    Map<String, dynamic> json({Object? review, Object? paymentAllowed}) => {
      'id': 42,
      'status': 'pending',
      'prescription_required': true,
      'delivery_address': '12 Admiralty Way, Lekki',
      'items': [
        {
          'medicine_id': 1,
          'medicine_name': 'Paracetamol 500 mg',
          'unit_price_kobo': 120000,
          'quantity': 2,
        },
      ],
      'subtotal_kobo': 240000,
      'service_fee_kobo': 19990,
      'delivery_fee_kobo': 60000,
      'total_kobo': 319990,
      'prescription_review': ?review,
      'payment_allowed': ?paymentAllowed,
    };

    test('reads the fee breakdown and the lines', () {
      final order = CheckoutOrder.fromJson(json(review: 'pending'));
      expect(order.subtotalKobo, 240000);
      expect(order.serviceFeeKobo, 19990);
      expect(order.deliveryFeeKobo, 60000);
      expect(order.totalKobo, 319990);
      expect(order.items.single.lineTotalKobo, 240000);
    });

    test('payment is never allowed unless the server says so', () {
      expect(CheckoutOrder.fromJson(json()).paymentAllowed, isFalse);
      expect(
        CheckoutOrder.fromJson(
          json(review: 'approved', paymentAllowed: true),
        ).paymentAllowed,
        isTrue,
      );
    });

    test('a pending review blocks payment and shows as waiting', () {
      final order = CheckoutOrder.fromJson(
        json(review: 'pending', paymentAllowed: false),
      );
      expect(order.isWaitingForReview, isTrue);
      expect(order.paymentAllowed, isFalse);
    });

    test('a rejected review is reported as rejected', () {
      final order = CheckoutOrder.fromJson(json(review: 'rejected'));
      expect(order.isRejected, isTrue);
      expect(order.paymentAllowed, isFalse);
    });

    test('an unknown review value is treated as not required', () {
      expect(
        CheckoutOrder.fromJson(
          json(review: 'something_new'),
        ).prescriptionReview,
        PrescriptionReview.notRequired,
      );
    });
  });

  group('PaymentSession.isTrusted', () {
    test('accepts only https Paystack addresses', () {
      expect(
        PaymentSession.isTrusted(
          Uri.parse('https://checkout.paystack.com/abc'),
        ),
        isTrue,
      );
      expect(
        PaymentSession.isTrusted(Uri.parse('https://paystack.com/pay/abc')),
        isTrue,
      );
      expect(
        PaymentSession.isTrusted(Uri.parse('http://checkout.paystack.com/abc')),
        isFalse,
      );
      expect(
        PaymentSession.isTrusted(
          Uri.parse('https://paystack.com.evil.example/abc'),
        ),
        isFalse,
      );
      expect(
        PaymentSession.isTrusted(
          Uri.parse('https://evil.example/paystack.com'),
        ),
        isFalse,
      );
      expect(
        PaymentSession.isTrusted(Uri.parse('javascript:alert(1)')),
        isFalse,
      );
    });

    test('refuses embedded credentials, odd ports and custom schemes', () {
      for (final address in [
        'https://user:pass@checkout.paystack.com/abc',
        'https://checkout.paystack.com:8443/abc',
        'paystack://checkout.paystack.com/abc',
        'intent://checkout.paystack.com/abc',
        'https://evilpaystack.com/abc',
      ]) {
        expect(PaymentSession.isTrusted(Uri.parse(address)), isFalse,
            reason: address);
      }
      expect(
        PaymentSession.isTrusted(
          Uri.parse('https://checkout.paystack.com:443/abc'),
        ),
        isTrue,
      );
    });
  });
}
