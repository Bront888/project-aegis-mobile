import '../../../core/config/app_flags.dart';
import '../../../core/network/api_client.dart';
import '../../auth/data/repositories/mock_document_upload_repository.dart';
import '../../auth/domain/repositories/document_upload_repository.dart';
import '../../auth/presentation/live_document_uploads.dart';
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
class ShopDependencies {
  ShopDependencies({
    CatalogRepository? catalog,
    CheckoutRepository? checkout,
    DocumentUploadRepository? uploads,
    PatientPrescriptionsRepository? prescriptions,
    this.payment = const UrlPaymentLauncher(),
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
               : PatientPrescriptionsRepositoryImpl(ApiClient()));

  final CatalogRepository catalog;
  final CheckoutRepository checkout;
  final DocumentUploadRepository uploads;
  final PatientPrescriptionsRepository prescriptions;
  final PaymentLauncher payment;
}
