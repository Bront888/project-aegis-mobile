import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/coverage/data/coverage_repository_impl.dart';
import 'package:project_aegis_mobile/features/coverage/data/mock_coverage_repository.dart';
import 'package:project_aegis_mobile/features/coverage/domain/coverage.dart';
import 'package:project_aegis_mobile/features/shop/data/api_catalog_repository.dart';
import 'package:project_aegis_mobile/features/shop/data/api_checkout_repository.dart';
import 'package:project_aegis_mobile/features/shop/domain/entities/shop_entities.dart';
import 'package:project_aegis_mobile/features/shop/domain/repositories/checkout_repository.dart';
import 'package:project_aegis_mobile/features/shop/presentation/shop_dependencies.dart';

import '../../support/recording_http.dart';

const _address = '12 Railway Road, Otukpo, Benue';
const _items = [CheckoutItem(medicineId: 1, quantity: 2)];

Map<String, Object?> _order() => {
  'id': 9001,
  'medicine_name': 'Medicine order',
  'quantity': 2,
  'status': 'pending',
  'delivery_address': _address,
  'delivery_town': 'Otukpo',
  'items': [],
  'total_kobo': 100000,
  'payment_allowed': true,
};

void main() {
  group('catalog sends the town as a query parameter', () {
    test('GET /catalog/medicines', () async {
      final adapter = RecordingAdapter([
        const Reply(200, {'items': [], 'total': 0}),
      ]);

      await ApiCatalogRepository(
        apiClientFor(adapter),
      ).search(query: 'para', town: ' Otukpo ');

      expect(adapter.last.path, '/catalog/medicines');
      expect(adapter.last.queryParameters, {
        'town': 'Otukpo',
        'search': 'para',
        'limit': 20,
        'offset': 0,
      });
    });

    test('GET /catalog/medicines/{id}', () async {
      final adapter = RecordingAdapter([
        const Reply(200, {
          'id': 7,
          'name': 'Paracetamol',
          'requires_prescription': false,
          'offers': [],
        }),
      ]);

      await ApiCatalogRepository(
        apiClientFor(adapter),
      ).detail(7, town: 'Otukpo');

      expect(adapter.last.path, '/catalog/medicines/7');
      expect(adapter.last.queryParameters, {'town': 'Otukpo'});
    });

    test('no town, no parameter; a long town is cut to 80', () {
      expect(ApiCatalogRepository.townQuery(null), isEmpty);
      expect(ApiCatalogRepository.townQuery('   '), isEmpty);
      expect(
        (ApiCatalogRepository.townQuery('t' * 120)['town']! as String).length,
        80,
      );
    });
  });

  group('checkout sends delivery_town', () {
    test('next to delivery_address and items, exactly', () async {
      final adapter = RecordingAdapter([Reply(201, _order())]);

      final order = await ApiCheckoutRepository(apiClientFor(adapter)).checkout(
        pharmacyId: 4,
        deliveryAddress: _address,
        items: _items,
        deliveryTown: 'Otukpo',
      );

      expect(adapter.bodyOf(0), {
        'pharmacy_id': 4,
        'delivery_address': _address,
        'delivery_town': 'Otukpo',
        'items': [
          {'medicine_id': 1, 'quantity': 2},
        ],
      });
      expect(order.deliveryTown, 'Otukpo');
    });

    test('a town id replaces the name (contract update #10)', () {
      expect(
        ApiCheckoutRepository.checkoutBody(
          pharmacyId: 4,
          deliveryAddress: _address,
          items: _items,
          deliveryTown: 'Otukpo',
          deliveryTownId: 131,
        ),
        {
          'pharmacy_id': 4,
          'delivery_address': _address,
          'delivery_town_id': 131,
          'items': [
            {'medicine_id': 1, 'quantity': 2},
          ],
        },
      );
    });

    test('catalog sends town_id and no town name', () {
      expect(ApiCatalogRepository.townQuery('Otukpo', townId: 131), {'town_id': 131});
    });

    test('no town chosen sends no delivery_town', () {
      expect(
        ApiCheckoutRepository.checkoutBody(
          pharmacyId: 4,
          deliveryAddress: _address,
          items: _items,
        ).containsKey('delivery_town'),
        isFalse,
      );
    });

    test('422 "not here yet" becomes exactly the shared text', () async {
      final adapter = RecordingAdapter([
        const Reply(422, {
          'detail': 'We are not here yet. We will get here soon.',
        }),
      ]);

      await expectLater(
        ApiCheckoutRepository(apiClientFor(adapter)).checkout(
          pharmacyId: 4,
          deliveryAddress: _address,
          items: _items,
          deliveryTown: 'Makurdi',
        ),
        throwsA(
          isA<CheckoutRejected>().having(
            (e) => e.message,
            'message',
            notHereYetText,
          ),
        ),
      );
    });
  });

  test('coverage defaults to the live API, the mock only in demo builds', () {
    expect(ShopDependencies().coverage, isA<CoverageRepositoryImpl>());
    expect(
      ShopDependencies(demo: true).coverage,
      isA<MockCoverageRepository>(),
    );
  });
}
