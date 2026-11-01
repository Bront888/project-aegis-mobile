import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/shop/domain/entities/shop_entities.dart';
import 'package:project_aegis_mobile/features/shop/presentation/controllers/cart_controller.dart';

CatalogMedicine _medicine({
  int id = 1,
  String name = 'Paracetamol',
  bool rx = false,
}) => CatalogMedicine(
  id: id,
  name: name,
  requiresPrescription: rx,
  fromPriceKobo: 120000,
  pharmaciesAvailable: 1,
  strength: '500 mg',
);

MedicineOffer _offer({
  int pharmacyId = 1,
  int price = 120000,
  int stock = 10,
}) => MedicineOffer(
  pharmacyId: pharmacyId,
  pharmacyName: 'HealthPlus Lekki',
  priceKobo: price,
  stockQuantity: stock,
);

void main() {
  group('CartController', () {
    test('adding the same medicine twice raises the quantity', () {
      final cart = CartController();
      expect(cart.add(_medicine(), _offer()), isTrue);
      expect(cart.add(_medicine(), _offer()), isTrue);

      expect(cart.lines, hasLength(1));
      expect(cart.lines.single.quantity, 2);
      expect(cart.itemCount, 2);
      expect(cart.estimatedSubtotalKobo, 240000);
    });

    test('a second pharmacy is refused, not silently mixed', () {
      final cart = CartController();
      cart.add(_medicine(), _offer());

      expect(cart.conflictsWith(2), isTrue);
      expect(cart.add(_medicine(id: 2), _offer(pharmacyId: 2)), isFalse);
      expect(cart.lines, hasLength(1));
      expect(cart.pharmacyId, 1);
    });

    test('replaceWith starts a fresh cart at the new pharmacy', () {
      final cart = CartController();
      cart.add(_medicine(), _offer());
      cart.replaceWith(
        _medicine(id: 2, name: 'Ibuprofen'),
        _offer(pharmacyId: 2),
      );

      expect(cart.lines, hasLength(1));
      expect(cart.pharmacyId, 2);
      expect(cart.lines.single.medicineId, 2);
    });

    test('quantity never passes the stock on the offer', () {
      final cart = CartController();
      cart.add(_medicine(), _offer(stock: 2));

      expect(cart.add(_medicine(), _offer(stock: 2)), isTrue);
      expect(cart.add(_medicine(), _offer(stock: 2)), isFalse);
      expect(cart.lines.single.quantity, 2);

      cart.setQuantity(1, 99);
      expect(cart.lines.single.quantity, 2);
    });

    test('an out of stock offer cannot be added', () {
      final cart = CartController();
      expect(cart.add(_medicine(), _offer(stock: 0)), isFalse);
      expect(cart.isEmpty, isTrue);
    });

    test('dropping to zero removes the line and clears the pharmacy', () {
      final cart = CartController();
      cart.add(_medicine(), _offer());
      cart.setQuantity(1, 0);

      expect(cart.isEmpty, isTrue);
      expect(cart.pharmacyId, isNull);
      expect(cart.pharmacyName, isNull);
    });

    test('needsPrescription follows the medicines in the cart', () {
      final cart = CartController();
      cart.add(_medicine(), _offer());
      expect(cart.needsPrescription, isFalse);

      cart.add(_medicine(id: 4, name: 'Amoxicillin', rx: true), _offer());
      expect(cart.needsPrescription, isTrue);
    });

    test('checkout items carry ids and quantities only, never a price', () {
      final cart = CartController();
      cart.add(_medicine(), _offer());
      cart.add(_medicine(), _offer());

      final items = cart.toCheckoutItems();
      expect(items, hasLength(1));
      expect(items.single.toJson(), {'medicine_id': 1, 'quantity': 2});
      expect(items.single.toJson().keys, isNot(contains('price_kobo')));
    });

    test('notifies listeners when the cart changes', () {
      final cart = CartController();
      var notified = 0;
      cart.addListener(() => notified++);

      cart.add(_medicine(), _offer());
      cart.setQuantity(1, 3);
      cart.clear();

      expect(notified, 3);
    });
  });
}
