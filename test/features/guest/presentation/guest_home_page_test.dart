import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/theme/app_theme.dart';
import 'package:project_aegis_mobile/features/auth/presentation/pages/login_role_page.dart';
import 'package:project_aegis_mobile/features/coverage/data/mock_coverage_repository.dart';
import 'package:project_aegis_mobile/features/coverage/presentation/town_store.dart';
import 'package:project_aegis_mobile/features/guest/presentation/pages/guest_home_page.dart';
import 'package:project_aegis_mobile/features/shop/data/mock_prescriptions_repository.dart';
import 'package:project_aegis_mobile/features/shop/data/mock_shop_repositories.dart';
import 'package:project_aegis_mobile/features/shop/domain/entities/shop_entities.dart';
import 'package:project_aegis_mobile/features/shop/presentation/controllers/cart_controller.dart';
import 'package:project_aegis_mobile/features/shop/presentation/pages/checkout_page.dart';
import 'package:project_aegis_mobile/features/shop/presentation/shop_dependencies.dart';


void useTallScreen(WidgetTester tester) {
  tester.view.physicalSize = const Size(900, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

const _paracetamol = CatalogMedicine(
  id: 1,
  name: 'Paracetamol',
  strength: '500 mg',
  requiresPrescription: false,
  fromPriceKobo: 120000,
  pharmaciesAvailable: 1,
  category: 'Pain & fever',
  dosageForm: 'Tablet',
);

const _offer = MedicineOffer(
  pharmacyId: 1,
  pharmacyName: 'HealthPlus Lekki',
  city: 'Lekki',
  priceKobo: 120000,
  stockQuantity: 10,
);

ShopDependencies _shop(void Function(BuildContext) gate) => ShopDependencies(
      catalog: MockCatalogRepository(delay: Duration.zero),
      checkout: MockCheckoutRepository(delay: Duration.zero),
      prescriptions: MockPrescriptionsRepository(),
      coverage: MockCoverageRepository(),
      towns: TownStore(),
      onGuestCheckout: gate,
    );

Widget _app({DateTime? now, CartController? cart}) => MaterialApp(
      theme: AppTheme.light(),
      home: GuestHomePage(
        shopBuilder: _shop,
        cart: cart,
        clock: () => now ?? DateTime(2026, 11, 17, 9),
      ),
    );

void main() {
  testWidgets('greets the guest by time of day', (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(_app(now: DateTime(2026, 11, 17, 9)));
    expect(find.text('Good morning, Guest'), findsOneWidget);

    await tester.pumpWidget(_app(now: DateTime(2026, 11, 17, 20)));
    await tester.pump();
    expect(find.text('Good evening, Guest'), findsOneWidget);
    // Let the cards finish loading so no timer outlives the test.
    await tester.pumpAndSettle();
  });

  testWidgets('shows the locked pharmacies card, not pharmacy data',
      (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('Active pharmacies in your area'), findsOneWidget);
    expect(find.text('Sign up to view pharmacies near you'), findsOneWidget);
    expect(find.text('Browse freely. Sign up to order.'), findsOneWidget);

    await tester.tap(find.text('Create an account'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginRolePage), findsOneWidget);
  });

  testWidgets('lists medicines from the public catalog', (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('Need a medicine?'), findsOneWidget);
    expect(find.text('See\nmore'), findsOneWidget);
  });

  testWidgets('Upload prescription asks a guest to create an account',
      (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(_app());

    await tester.tap(find.text('Upload prescription'));
    await tester.pumpAndSettle();

    expect(find.text('Create an account to continue'), findsOneWidget);
  });

  testWidgets('a guest can fill a cart, but Checkout asks for an account',
      (tester) async {
    useTallScreen(tester);
    final cart = CartController()..add(_paracetamol, _offer);
    addTearDown(cart.dispose);
    await tester.pumpWidget(_app(cart: cart));

    await tester.tap(find.byTooltip('Cart, 1 items'));
    await tester.pumpAndSettle();
    expect(find.text('Your cart'), findsOneWidget);

    await tester.tap(find.text('Checkout'));
    await tester.pumpAndSettle();

    expect(find.text('Create an account to continue'), findsOneWidget);
    expect(find.byType(CheckoutPage), findsNothing);
  });

  testWidgets('orders, care and notifications are locked behind an account',
      (tester) async {
    useTallScreen(tester);
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(find.text('View orders'), findsNothing);
    expect(find.text('View profile'), findsNothing);

    for (final label in ['My orders', 'Care & follow-up']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text('Create an account to continue'), findsOneWidget);
      await tester.tap(find.text('Continue browsing'));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byTooltip('Care updates'));
    await tester.pumpAndSettle();
    expect(find.text('Create an account to continue'), findsOneWidget);
  });
}
