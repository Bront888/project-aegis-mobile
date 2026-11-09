import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/shop/data/api_catalog_repository.dart';

import '../../support/recording_http.dart';

Map<String, Object?> _medicine(int id) => {
  'id': id,
  'name': 'Paracetamol',
  'generic_name': 'Acetaminophen',
  'category': 'Pain relief',
  'strength': '500 mg',
  'dosage_form': 'tablet',
  'description': null,
  'requires_prescription': false,
  'from_price_kobo': 19990,
  'pharmacies_available': 3,
};

void main() {
  test('an empty catalog is an empty result, not an error', () async {
    final adapter = RecordingAdapter([
      const Reply(200, {'items': [], 'total': 0}),
    ]);

    final result = await ApiCatalogRepository(apiClientFor(adapter)).search();

    expect(result.items, isEmpty);
    expect(result.total, 0);
    expect(adapter.last.path, '/catalog/medicines');
    expect(adapter.last.queryParameters, {'limit': 20, 'offset': 0});
  });

  test('pages through results with limit and offset', () async {
    final adapter = RecordingAdapter([
      Reply(200, {
        'items': [_medicine(21), _medicine(22)],
        'total': 42,
      }),
    ]);

    final result = await ApiCatalogRepository(
      apiClientFor(adapter),
    ).search(query: '  para ', category: 'Pain relief', offset: 20, limit: 20);

    expect(adapter.last.queryParameters, {
      'search': 'para',
      'category': 'Pain relief',
      'limit': 20,
      'offset': 20,
    });
    expect(result.total, 42);
    expect(result.items.map((m) => m.id), [21, 22]);
    expect(result.items.first.fromPriceKobo, 19990);
    expect(result.items.first.title, 'Paracetamol 500 mg');
  });

  test('keeps every parameter inside the server limits', () {
    final query = ApiCatalogRepository.queryFor(
      query: 'x' * 200,
      offset: -5,
      limit: 500,
    );

    expect((query['search']! as String).length, 80);
    expect(query['limit'], 50);
    expect(query['offset'], 0);
    expect(ApiCatalogRepository.queryFor(limit: 0)['limit'], 1);
  });

  test('reads a medicine with its pharmacy offers', () async {
    final adapter = RecordingAdapter([
      Reply(200, {
        ..._medicine(7),
        'offers': [
          {
            'pharmacy_id': 4,
            'pharmacy_name': 'Lekki Pharmacy',
            'city': 'Lagos',
            'price_kobo': 21000,
            'stock_quantity': 12,
          },
        ],
      }),
    ]);

    final detail = await ApiCatalogRepository(apiClientFor(adapter)).detail(7);

    expect(adapter.last.path, '/catalog/medicines/7');
    expect(detail.medicine.id, 7);
    expect(detail.offers.single.pharmacyId, 4);
    expect(detail.offers.single.priceKobo, 21000);
  });
}
