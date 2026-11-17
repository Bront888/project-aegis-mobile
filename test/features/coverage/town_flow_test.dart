import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/skeleton.dart';
import 'package:project_aegis_mobile/features/coverage/data/mock_coverage_repository.dart';
import 'package:project_aegis_mobile/features/coverage/domain/coverage.dart';
import 'package:project_aegis_mobile/features/coverage/presentation/pages/town_picker_page.dart';
import 'package:project_aegis_mobile/features/coverage/presentation/town_store.dart';
import 'package:project_aegis_mobile/features/location/data/mock_location_repository.dart';
import 'package:project_aegis_mobile/features/shop/data/mock_prescriptions_repository.dart';
import 'package:project_aegis_mobile/features/shop/data/mock_shop_repositories.dart';
import 'package:project_aegis_mobile/features/shop/domain/entities/shop_entities.dart';
import 'package:project_aegis_mobile/features/shop/domain/repositories/catalog_repository.dart';
import 'package:project_aegis_mobile/features/shop/presentation/controllers/cart_controller.dart';
import 'package:project_aegis_mobile/features/shop/presentation/pages/catalog_page.dart';
import 'package:project_aegis_mobile/features/shop/presentation/shop_dependencies.dart';
import 'package:project_aegis_mobile/features/auth/data/repositories/mock_document_upload_repository.dart';

const _otukpo = Town(town: 'otukpo', displayName: 'Otukpo', id: 131);
const _gboko = Town(town: 'gboko', displayName: 'Gboko', id: 111);

/// Saving takes real time on a phone (secure storage). The picker is replaced
/// by the catalog while it waits, which once left the catalog never loading.
class _SlowStorage extends InMemoryTownStorage {
  @override
  Future<void> write(Town town) async {
    await Future<void>.delayed(const Duration(milliseconds: 300));
    await super.write(town);
  }
}

class _Failing implements CoverageRepository {
  _Failing(this.error);
  final Object error;
  int calls = 0;

  @override
  Future<List<Town>> towns() async {
    calls++;
    throw error;
  }

  // The picker checks coverage with covered(), so that is where it must fail.
  @override
  Future<bool> covered(Town town) async {
    calls++;
    throw error;
  }
}

class _Recording extends MockCatalogRepository {
  _Recording() : super(delay: Duration.zero);
  final towns = <String?>[];

  @override
  Future<CatalogResult> search({
    String query = '',
    String? category,
    int offset = 0,
    int limit = 20,
    String? town,
    int? townId,
  }) {
    towns.add(town);
    return super.search(
      query: query,
      category: category,
      offset: offset,
      limit: limit,
      town: town,
      townId: townId,
    );
  }
}

ShopDependencies _deps(TownStore store, {CatalogRepository? catalog, CoverageRepository? coverage}) =>
    ShopDependencies(
      catalog: catalog ?? MockCatalogRepository(delay: Duration.zero),
      checkout: MockCheckoutRepository(delay: Duration.zero),
      prescriptions: MockPrescriptionsRepository(),
      uploads: const MockDocumentUploadRepository(delay: Duration.zero),
      coverage: coverage ?? MockCoverageRepository(delay: Duration.zero),
      location: MockLocationRepository(delay: Duration.zero),
      townIds: true,
      towns: store,
    );

Widget _app(Widget home) => MaterialApp(home: home);

/// Walks State → LGA → Town in the shared picker.
Future<void> _pick(WidgetTester tester, String state, String lga, String town) async {
  await tester.tap(find.widgetWithText(ListTile, state));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ListTile, lga));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(ListTile, town));
  await tester.pumpAndSettle();
}

TownPickerPage _page({
  CoverageRepository? coverage,
  TownStore? store,
  VoidCallback? onChosen,
  bool useIds = true,
}) =>
    TownPickerPage(
      repository: coverage ?? MockCoverageRepository(delay: Duration.zero),
      location: MockLocationRepository(delay: Duration.zero),
      store: store ?? TownStore(),
      useIds: useIds,
      onChosen: onChosen,
    );

void main() {
  group('TownStore', () {
    test('remembers the choice and forgets it on clear', () async {
      final storage = InMemoryTownStorage();
      final store = TownStore(storage: storage);
      expect(store.town, isNull);

      await store.select(_otukpo);
      expect(store.town, _otukpo);

      final reopened = TownStore(storage: storage);
      await reopened.load();
      expect(reopened.isLoaded, isTrue);
      expect(reopened.town, _otukpo);

      await reopened.clear();
      expect(reopened.town, isNull);
      expect(await storage.read(), isNull);
    });
  });

  group('TownPickerPage', () {
    testWidgets('walks state, LGA, town and remembers a served town with its id', (tester) async {
      final store = TownStore();
      var chosen = 0;
      await tester.pumpWidget(_app(_page(store: store, onChosen: () => chosen++)));
      await tester.pumpAndSettle();

      await _pick(tester, 'Benue', 'Makurdi', 'Makurdi');

      expect(store.town?.displayName, 'Makurdi');
      expect(store.town?.id, 121);
      expect(store.town?.state, 'Benue');
      expect(chosen, 1);
    });

    testWidgets('names only while ids are off', (tester) async {
      final store = TownStore();
      await tester.pumpWidget(_app(_page(store: store, useIds: false, onChosen: () {})));
      await tester.pumpAndSettle();

      await _pick(tester, 'Benue', 'Makurdi', 'Makurdi');
      expect(store.town?.id, isNull);
    });

    testWidgets('a listed town nobody serves gets the fixed message and is not saved', (tester) async {
      final store = TownStore();
      await tester.pumpWidget(_app(_page(store: store)));
      await tester.pumpAndSettle();

      await _pick(tester, 'Lagos', 'Ikeja', 'Ikeja');

      expect(find.text(notHereYetText), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(store.town, isNull);

      await tester.tap(find.text('Choose another town'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(ListTile, 'Benue'), findsOneWidget);
    });

    testWidgets('"My town isn\'t listed" shows the fixed message and no form for a patient', (tester) async {
      await tester.pumpWidget(_app(_page()));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ListTile, 'Benue'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Makurdi'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('My town isn’t listed'));
      await tester.pumpAndSettle();

      expect(find.text(notHereYetText), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('shows the OpenStreetMap credit', (tester) async {
      await tester.pumpWidget(_app(_page()));
      await tester.pumpAndSettle();
      expect(find.textContaining('© OpenStreetMap contributors'), findsOneWidget);
    });

    testWidgets('a failed coverage check offers another try, throttling politely', (tester) async {
      await tester.pumpWidget(
        _app(_page(coverage: _Failing(const CoverageRateLimited()))),
      );
      await tester.pumpAndSettle();

      await _pick(tester, 'Benue', 'Makurdi', 'Makurdi');
      expect(find.text('Please try again in a moment.'), findsOneWidget);
    });
  });

  group('catalog and the town', () {
    testWidgets('with no town chosen the picker comes first, the catalog after', (tester) async {
      final store = TownStore();
      final catalog = _Recording();
      await tester.pumpWidget(_app(CatalogPage(dependencies: _deps(store, catalog: catalog))));
      await tester.pumpAndSettle();

      expect(find.text('Where are you?'), findsOneWidget);
      expect(catalog.towns, isEmpty);

      await _pick(tester, 'Benue', 'Otukpo', 'Otukpo');

      expect(find.text('Find medicine'), findsOneWidget);
      expect(find.text('Delivering to Otukpo'), findsOneWidget);
      expect(catalog.towns, ['Otukpo']);
    });

    testWidgets('the list loads after the first pick even when saving the town is slow', (tester) async {
      final store = TownStore(storage: _SlowStorage());
      final catalog = _Recording();
      await tester.pumpWidget(_app(CatalogPage(dependencies: _deps(store, catalog: catalog))));
      await tester.pumpAndSettle();

      await _pick(tester, 'Benue', 'Otukpo', 'Otukpo');
      await tester.pumpAndSettle();

      expect(catalog.towns, ['Otukpo']);
      expect(find.byType(SkeletonList), findsNothing);
    });

    testWidgets('a saved town goes straight to the catalog and rides on every search', (tester) async {
      final store = TownStore()..select(_gboko);
      final catalog = _Recording();
      await tester.pumpWidget(_app(CatalogPage(dependencies: _deps(store, catalog: catalog))));
      await tester.pumpAndSettle();

      expect(find.text('Where are you?'), findsNothing);
      expect(catalog.towns.single, 'Gboko');
    });

    testWidgets('changing town empties the cart and tells the person', (tester) async {
      final store = TownStore()..select(_otukpo);
      final cart = CartController();
      final catalog = MockCatalogRepository(delay: Duration.zero);
      await tester.pumpWidget(
        _app(CatalogPage(dependencies: _deps(store, catalog: catalog), cart: cart)),
      );
      await tester.pumpAndSettle();

      // The mock waits on a timer, which the test clock only fires when
      // pumped; read the sample data on the real clock instead.
      final result = (await tester.runAsync(() => catalog.search()))!;
      final detail = (await tester.runAsync(
        () => catalog.detail(result.items.first.id),
      ))!;
      cart.add(result.items.first, detail.offers.first);
      expect(cart.itemCount, 1);

      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();
      await _pick(tester, 'Benue', 'Gboko', 'Gboko');

      expect(cart.itemCount, 0);
      expect(find.textContaining('Your cart was emptied'), findsOneWidget);
      expect(find.text('Delivering to Gboko'), findsOneWidget);
    });
  });
}
