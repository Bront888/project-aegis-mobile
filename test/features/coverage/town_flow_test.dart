import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/coverage/data/mock_coverage_repository.dart';
import 'package:project_aegis_mobile/features/coverage/domain/coverage.dart';
import 'package:project_aegis_mobile/features/coverage/presentation/pages/town_picker_page.dart';
import 'package:project_aegis_mobile/features/coverage/presentation/town_store.dart';
import 'package:project_aegis_mobile/features/shop/data/mock_prescriptions_repository.dart';
import 'package:project_aegis_mobile/features/shop/data/mock_shop_repositories.dart';
import 'package:project_aegis_mobile/features/shop/domain/entities/shop_entities.dart';
import 'package:project_aegis_mobile/features/shop/domain/repositories/catalog_repository.dart';
import 'package:project_aegis_mobile/features/shop/presentation/controllers/cart_controller.dart';
import 'package:project_aegis_mobile/features/shop/presentation/pages/catalog_page.dart';
import 'package:project_aegis_mobile/features/shop/presentation/shop_dependencies.dart';
import 'package:project_aegis_mobile/features/auth/data/repositories/mock_document_upload_repository.dart';

const _otukpo = Town(town: 'otukpo', displayName: 'Otukpo');
const _gboko = Town(town: 'gboko', displayName: 'Gboko');

class _Failing implements CoverageRepository {
  _Failing(this.error);
  final Object error;
  int calls = 0;

  @override
  Future<List<Town>> towns() async {
    calls++;
    throw error;
  }

  @override
  Future<bool> covered(String town) async => false;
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
  }) {
    towns.add(town);
    return super.search(
      query: query,
      category: category,
      offset: offset,
      limit: limit,
      town: town,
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
      towns: store,
    );

Widget _app(Widget home) => MaterialApp(home: home);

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
    testWidgets('lists the towns and remembers the one tapped', (tester) async {
      final store = TownStore();
      var chosen = 0;
      await tester.pumpWidget(
        _app(
          TownPickerPage(
            repository: MockCoverageRepository(delay: Duration.zero),
            store: store,
            onChosen: () => chosen++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Otukpo'), findsOneWidget);
      expect(find.text('Makurdi'), findsOneWidget);

      await tester.tap(find.text('Makurdi'));
      await tester.pumpAndSettle();

      expect(store.town?.displayName, 'Makurdi');
      expect(chosen, 1);
    });

    testWidgets('no towns at all shows the fixed message', (tester) async {
      await tester.pumpWidget(
        _app(
          TownPickerPage(
            repository: MockCoverageRepository(towns: const [], delay: Duration.zero),
            store: TownStore(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(notHereYetText), findsOneWidget);
    });

    testWidgets('"My town isn\'t here" shows the fixed message and no form', (tester) async {
      await tester.pumpWidget(
        _app(
          TownPickerPage(
            repository: MockCoverageRepository(delay: Duration.zero),
            store: TownStore(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('My town isn’t here'));
      await tester.pumpAndSettle();

      expect(find.text(notHereYetText), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(TextFormField), findsNothing);

      await tester.tap(find.text('Choose another town'));
      await tester.pumpAndSettle();
      expect(find.text('Otukpo'), findsOneWidget);
    });

    testWidgets('a failed load offers a retry; throttling is polite', (tester) async {
      final repo = _Failing(const CoverageRateLimited());
      await tester.pumpWidget(
        _app(TownPickerPage(repository: repo, store: TownStore())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Please try again in a moment.'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(repo.calls, 2);
    });

    testWidgets('search appears only for long lists', (tester) async {
      final many = [
        for (var i = 0; i < 9; i++) Town(town: 't$i', displayName: 'Town $i'),
      ];
      await tester.pumpWidget(
        _app(
          TownPickerPage(
            repository: MockCoverageRepository(towns: many, delay: Duration.zero),
            store: TownStore(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'town 7');
      await tester.pump();
      expect(find.text('Town 7'), findsOneWidget);
      expect(find.text('Town 3'), findsNothing);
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

      await tester.tap(find.text('Otukpo'));
      await tester.pumpAndSettle();

      expect(find.text('Find medicine'), findsOneWidget);
      expect(find.text('Delivering to Otukpo'), findsOneWidget);
      expect(catalog.towns, ['Otukpo']);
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
      await tester.tap(find.text('Gboko'));
      await tester.pumpAndSettle();

      expect(cart.itemCount, 0);
      expect(find.textContaining('Your cart was emptied'), findsOneWidget);
      expect(find.text('Delivering to Gboko'), findsOneWidget);
    });
  });
}
