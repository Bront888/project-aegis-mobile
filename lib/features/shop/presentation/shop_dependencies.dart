import 'package:flutter/widgets.dart';

import '../../../core/config/app_flags.dart';
import '../../../core/network/api_client.dart';
import '../../auth/data/repositories/mock_document_upload_repository.dart';
import '../../auth/domain/repositories/document_upload_repository.dart';
import '../../auth/presentation/live_document_uploads.dart';
import '../../coverage/data/coverage_repository_impl.dart';
import '../../coverage/data/mock_coverage_repository.dart';
import '../../coverage/domain/coverage.dart';
import '../../coverage/presentation/town_store.dart';
import '../../location/data/location_repository_impl.dart';
import '../../location/data/mock_location_repository.dart';
import '../../location/domain/location.dart';
import '../../patient/data/repositories/patient_prescriptions_repository_impl.dart';
import '../../patient/domain/repositories/patient_prescriptions_repository.dart';
import '../data/api_catalog_repository.dart';
import '../data/api_checkout_repository.dart';
import '../data/mock_prescriptions_repository.dart';
import '../data/mock_shop_repositories.dart';
import '../data/url_payment_launcher.dart';
import '../domain/payment_launcher.dart';
import '../domain/repositories/catalog_repository.dart';
import '../domain/repositories/checkout_repository.dart';

/// Everything the shop screens need, in one place so pages stay small.
///
/// Defaults are the live API (contract update #5): catalog, checkout,
/// payment start, prescriptions and uploads. The server prices every order;
/// the app computes no fees. Sample data is used only when a test passes it
/// in, or in a demo build (`--dart-define=OSBRONT_MOCKS=true`), which shows
/// a "Demo data" label on every screen.
///
/// Town coverage (roadmap #8) is live too: `/coverage/towns` and
/// `/coverage/check`.
class ShopDependencies {
  ShopDependencies({
    CatalogRepository? catalog,
    CheckoutRepository? checkout,
    DocumentUploadRepository? uploads,
    PatientPrescriptionsRepository? prescriptions,
    CoverageRepository? coverage,
    TownStore? towns,
    LocationRepository? location,
    bool? townIds,
    this.payment = const UrlPaymentLauncher(),
    this.onGuestCheckout,
    bool demo = AppFlags.mocks,
  }) : catalog =
           catalog ??
           (demo ? MockCatalogRepository() : ApiCatalogRepository(ApiClient())),
       checkout =
           checkout ??
           (demo
               ? MockCheckoutRepository()
               : ApiCheckoutRepository(ApiClient())),
       uploads =
           uploads ??
           (demo
               ? const MockDocumentUploadRepository()
               : liveDocumentUploads()),
       prescriptions =
           prescriptions ??
           (demo
               ? MockPrescriptionsRepository()
               : PatientPrescriptionsRepositoryImpl(ApiClient())),
       coverage =
           coverage ??
           (demo
               ? MockCoverageRepository()
               : CoverageRepositoryImpl(ApiClient())),
       townIds = townIds ?? (demo || AppFlags.townIds),
       location =
           location ??
           (AppFlags.townIds && !demo
               ? LocationRepositoryImpl(ApiClient())
               : MockLocationRepository()),
       towns = towns ?? TownStore(storage: SecureTownStorage());

  final CatalogRepository catalog;
  final CheckoutRepository checkout;
  final DocumentUploadRepository uploads;
  final PatientPrescriptionsRepository prescriptions;
  final PaymentLauncher payment;

  /// Set only for a guest (no account). The cart's Checkout button calls it
  /// instead of opening checkout, so a guest is asked to sign in first. The
  /// server still refuses checkout without a token; this is the friendly
  /// front door, not the lock.
  final void Function(BuildContext context)? onGuestCheckout;

  /// Which towns we serve, and the one the patient chose (roadmap #8).
  final CoverageRepository coverage;
  final TownStore towns;

  /// The State → LGA → Town lists (contract update #10), and whether ids are
  /// sent instead of names.
  final LocationRepository location;
  final bool townIds;
}
