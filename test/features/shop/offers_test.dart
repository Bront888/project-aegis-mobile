import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/shop/data/api_catalog_repository.dart';
import 'package:project_aegis_mobile/features/shop/domain/entities/shop_entities.dart';

import '../../support/recording_http.dart';

Map<String, Object?> _offer({
  String stock = 'in',
  bool open = true,
  bool rx = false,
}) => {
  'medicine_id': 7,
  'name': 'Paracetamol',
  'generic_name': 'Acetaminophen',
  'strength': '500 mg',
  'dosage_form': 'Tablets',
  'pack': 'pack of 12',
  'requires_prescription': rx,
  'category': 'Pain & fever',
  'pharmacy_id': 3,
  'pharmacy_name': 'Ace Pharmacy',
  'town': 'Otukpo',
  'town_id': 11,
  'price_kobo': 120000,
  'stock_level': stock,
  'is_open': open,
};

void main() {
  group('offersQuery', () {
    test('sends only the sort and paging when no filter is on', () {
      expect(ApiCatalogRepository.offersQuery(const OfferFilters()), {
        'sort': 'price',
        'limit': 20,
        'offset': 0,
      });
    });

    test('sends no location of any kind unless a town id is chosen', () {
      final q = ApiCatalogRepository.offersQuery(const OfferFilters());
      expect(q.keys, isNot(contains('town_id')));
      expect(q.keys, isNot(contains('lat')));
      expect(q.keys, isNot(contains('lng')));
    });

    test('maps every filter to its parameter', () {
      final q = ApiCatalogRepository.offersQuery(
        const OfferFilters(
          query: ' para ',
          category: 'Malaria',
          townId: 11,
          openNow: true,
          noPrescription: true,
          inStock: true,
          minPriceKobo: 100,
          maxPriceKobo: 500000,
          sort: OfferSort.name,
        ),
        offset: 20,
      );
      expect(q, {
        'search': 'para',
        'category': 'Malaria',
        'town_id': 11,
        'open_now': true,
        'requires_prescription': false,
        'in_stock': true,
        'min_price_kobo': 100,
        'max_price_kobo': 500000,
        'sort': 'name',
        'limit': 20,
        'offset': 20,
      });
    });

    test('clamps paging and price to what the server accepts', () {
      final q = ApiCatalogRepository.offersQuery(
        const OfferFilters(maxPriceKobo: 999999999999),
        offset: 999999,
        limit: 500,
      );
      expect(q['limit'], 50);
      expect(q['offset'], 10000);
      expect(q['max_price_kobo'], ApiCatalogRepository.maxPriceKobo);
    });
  });

  group('CatalogOffer', () {
    test('reads a row and builds its subtitle', () {
      final o = CatalogOffer.fromJson(_offer());
      expect(o.subtitle, 'Tablets · pack of 12');
      expect(o.lowStock, isFalse);
      expect(o.isOpen, isTrue);
    });

    test('low stock caps what can be added', () {
      final o = CatalogOffer.fromJson(_offer(stock: 'low'));
      expect(o.lowStock, isTrue);
      expect(o.toCartOffer().stockQuantity, 5);
    });
  });

  test('offers() calls the flat offers endpoint', () async {
    final adapter = RecordingAdapter([
      Reply(200, {
        'items': [_offer()],
        'total': 1,
      }),
    ]);
    final result = await ApiCatalogRepository(
      apiClientFor(adapter),
    ).offers(filters: const OfferFilters(query: 'para'));
    expect(adapter.last.path, '/catalog/offers');
    expect(result.items.single.pharmacyName, 'Ace Pharmacy');
    expect(result.total, 1);
  });
}
