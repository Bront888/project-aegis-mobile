import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/app/presentation/widgets/demo_data_label.dart';
import 'package:project_aegis_mobile/core/config/app_flags.dart';
import 'package:project_aegis_mobile/features/auth/data/repositories/api_document_upload_repository.dart';
import 'package:project_aegis_mobile/features/auth/data/repositories/mock_document_upload_repository.dart';
import 'package:project_aegis_mobile/features/patient/data/repositories/patient_prescriptions_repository_impl.dart';
import 'package:project_aegis_mobile/features/shop/data/api_catalog_repository.dart';
import 'package:project_aegis_mobile/features/shop/data/api_checkout_repository.dart';
import 'package:project_aegis_mobile/features/shop/data/mock_prescriptions_repository.dart';
import 'package:project_aegis_mobile/features/shop/data/mock_shop_repositories.dart';
import 'package:project_aegis_mobile/features/shop/presentation/shop_dependencies.dart';

void main() {
  test('a normal build is not a demo build', () {
    expect(AppFlags.mocks, isFalse);
  });

  test('production defaults are the live API', () {
    final deps = ShopDependencies();

    expect(deps.catalog, isA<ApiCatalogRepository>());
    expect(deps.checkout, isA<ApiCheckoutRepository>());
    expect(deps.prescriptions, isA<PatientPrescriptionsRepositoryImpl>());
    expect(deps.uploads, isA<ApiDocumentUploadRepository>());
  });

  test('sample data only in a demo build', () {
    final deps = ShopDependencies(demo: true);

    expect(deps.catalog, isA<MockCatalogRepository>());
    expect(deps.checkout, isA<MockCheckoutRepository>());
    expect(deps.prescriptions, isA<MockPrescriptionsRepository>());
    expect(deps.uploads, isA<MockDocumentUploadRepository>());
  });

  group('DemoDataLabel', () {
    Widget host(Widget child) => MaterialApp(home: Scaffold(body: child));

    testWidgets('shows on demo builds', (tester) async {
      await tester.pumpWidget(
        host(const DemoDataLabel(visible: true, child: Text('Home'))),
      );
      expect(find.text('Demo data'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
    });

    testWidgets('shows nothing on normal builds', (tester) async {
      await tester.pumpWidget(host(const DemoDataLabel(child: Text('Home'))));
      expect(find.text('Demo data'), findsNothing);
      expect(find.text('Home'), findsOneWidget);
    });
  });
}
