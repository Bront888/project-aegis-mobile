import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/pharmacist/data/repositories/api_pharmacist_inventory_repository.dart';
import 'package:project_aegis_mobile/features/pharmacist/domain/repositories/pharmacist_inventory_repository.dart';
import 'package:project_aegis_mobile/features/shop/data/shop_api_errors.dart';

import '../../support/recording_http.dart';

const _item = {
  'medicine_id': 3,
  'name': 'Amoxicillin',
  'strength': '500 mg',
  'dosage_form': 'capsule',
  'requires_prescription': true,
  'price_kobo': 45000,
  'stock_quantity': 12,
  'is_available': true,
};

ApiPharmacistInventoryRepository _repo(RecordingAdapter adapter) =>
    ApiPharmacistInventoryRepository(apiClientFor(adapter));

Matcher _rejected(String message) => throwsA(
  isA<InventoryRejected>().having((e) => e.message, 'message', message),
);

void main() {
  test('lists the own inventory with no pharmacy id', () async {
    final adapter = RecordingAdapter([
      const Reply(200, [_item]),
    ]);

    final items = await _repo(adapter).list();

    expect(adapter.last.path, '/pharmacist/inventory');
    expect(adapter.last.queryParameters, isEmpty);
    expect(items.single.medicineId, 3);
    expect(items.single.title, 'Amoxicillin 500 mg');
    expect(items.single.priceKobo, 45000);
  });

  test('an empty inventory is an empty list', () async {
    expect(
      await _repo(RecordingAdapter([const Reply(200, [])])).list(),
      isEmpty,
    );
  });

  test('saves with exactly price, stock and availability', () async {
    final adapter = RecordingAdapter([const Reply(200, _item)]);

    final saved = await _repo(adapter).save(
      medicineId: 3,
      priceKobo: 45000,
      stockQuantity: 12,
      isAvailable: true,
    );

    expect(adapter.last.method, 'PUT');
    expect(adapter.last.path, '/pharmacist/inventory/3');
    expect(adapter.bodyOf(0), {
      'price_kobo': 45000,
      'stock_quantity': 12,
      'is_available': true,
    });
    expect(adapter.last.queryParameters, isEmpty);
    expect(saved.stockQuantity, 12);
  });

  test('out-of-range price or stock is refused before any request', () async {
    final adapter = RecordingAdapter([const Reply(200, _item)]);
    final repo = _repo(adapter);

    for (final (price, stock) in [
      (0, 1),
      (100000001, 1),
      (100, -1),
      (100, 100001),
    ]) {
      await expectLater(
        repo.save(
          medicineId: 3,
          priceKobo: price,
          stockQuantity: stock,
          isAvailable: true,
        ),
        throwsA(isA<InventoryRejected>()),
        reason: '$price / $stock',
      );
    }
    expect(adapter.requests, isEmpty);

    // The edges are allowed.
    await repo.save(
      medicineId: 3,
      priceKobo: 100000000,
      stockQuantity: 0,
      isAvailable: false,
    );
    await repo.save(
      medicineId: 3,
      priceKobo: 1,
      stockQuantity: 100000,
      isAvailable: true,
    );
    expect(adapter.requests, hasLength(2));
  });

  test('save errors become plain messages', () async {
    Future<void> check(Reply reply, String message) => expectLater(
      _repo(RecordingAdapter([reply])).save(
        medicineId: 3,
        priceKobo: 100,
        stockQuantity: 1,
        isAvailable: true,
      ),
      _rejected(message),
    );

    await check(
      const Reply(422, {'detail': 'Medicine is not in the catalog'}),
      'Medicine is not in the catalog',
    );
    await check(
      const Reply(422, {
        'detail': [
          {
            'loc': ['body', 'price_kobo'],
            'msg': 'bad',
            'type': 'x',
          },
        ],
      }),
      'Please check the price and stock, then try again.',
    );
    await check(
      const Reply(403, {'detail': 'Professional verification required'}),
      'Your account is still being reviewed.',
    );
    await check(
      const Reply(429, {'detail': 'slow'}),
      ShopMessages.tooManyAttempts,
    );
  });

  test('removes with DELETE and accepts 204', () async {
    final adapter = RecordingAdapter([const Reply(204)]);

    await _repo(adapter).remove(3);

    expect(adapter.last.method, 'DELETE');
    expect(adapter.last.path, '/pharmacist/inventory/3');
    expect(adapter.last.data, isNull);
  });

  test('removing something already gone says so plainly', () async {
    await expectLater(
      _repo(
        RecordingAdapter([
          const Reply(404, {'detail': 'Not found'}),
        ]),
      ).remove(3),
      _rejected('That medicine is not in your inventory any more.'),
    );
  });

  test('offline is our own text', () async {
    await expectLater(
      _repo(RecordingAdapter([], offline: true)).save(
        medicineId: 3,
        priceKobo: 100,
        stockQuantity: 1,
        isAvailable: true,
      ),
      _rejected(ShopMessages.offline),
    );
  });
}
