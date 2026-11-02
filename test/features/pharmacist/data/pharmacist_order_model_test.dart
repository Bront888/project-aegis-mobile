import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/pharmacist/data/models/pharmacist_order_model.dart';

void main() {
  group('PharmacistOrderModel', () {
    test('an old free-text order still parses', () {
      final order = PharmacistOrderModel.fromJson({
        'id': 5,
        'medicine_name': 'Paracetamol',
        'quantity': 2,
        'status': 'pending',
        'prescription_required': false,
      });

      expect(order.medicineName, 'Paracetamol');
      expect(order.quantity, 2);
      expect(order.isCatalogOrder, isFalse);
      expect(order.items, isEmpty);
      expect(order.pharmacyPayoutKobo, isNull);
    });

    test('a catalog order carries its lines and the pharmacy share', () {
      final order = PharmacistOrderModel.fromJson({
        'id': 9,
        'status': 'pending',
        'prescription_required': true,
        'prescription_review': 'pending',
        'payment_allowed': false,
        'items': [
          {
            'medicine_name': 'Amoxicillin 500 mg',
            'quantity': 2,
            'unit_price_kobo': 450000,
          },
          {
            'medicine_name': 'Paracetamol 500 mg',
            'quantity': 1,
            'unit_price_kobo': 120000,
          },
        ],
        'subtotal_kobo': 1020000,
        'pharmacy_payout_kobo': 948600,
      });

      expect(order.isCatalogOrder, isTrue);
      expect(order.items, hasLength(2));
      expect(order.items.first.lineTotalKobo, 900000);
      expect(order.medicineName, 'Amoxicillin 500 mg');
      expect(order.quantity, 3);
      expect(order.subtotalKobo, 1020000);
      expect(order.pharmacyPayoutKobo, 948600);
      expect(order.prescriptionReview, 'pending');
      expect(order.paymentAllowed, isFalse);
    });

    test('commission and other parties shares are never read', () {
      final order = PharmacistOrderModel.fromJson({
        'id': 9,
        'medicine_name': 'X',
        'quantity': 1,
        'status': 'pending',
        'commission_kobo': 71400,
        'courier_payout_kobo': 45000,
        'service_fee_kobo': 19990,
        'delivery_fee_kobo': 60000,
        'total_kobo': 1100000,
      });

      // There is nowhere on the entity to hold them, so they cannot be shown.
      expect(order.pharmacyPayoutKobo, isNull);
      expect(order.subtotalKobo, isNull);
    });

    test('rows of the wrong shape in items are skipped', () {
      final order = PharmacistOrderModel.fromJson({
        'id': 1,
        'medicine_name': 'X',
        'quantity': 1,
        'status': 'pending',
        'items': ['nonsense', 3],
      });

      expect(order.items, isEmpty);
    });
  });
}
