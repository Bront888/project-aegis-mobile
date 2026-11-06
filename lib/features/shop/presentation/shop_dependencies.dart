import '../../auth/domain/repositories/document_upload_repository.dart';
import '../../auth/presentation/live_document_uploads.dart';
import '../../patient/domain/repositories/patient_prescriptions_repository.dart';
import '../data/mock_prescriptions_repository.dart';
import '../data/mock_shop_repositories.dart';
import '../data/url_payment_launcher.dart';
import '../domain/payment_launcher.dart';
import '../domain/repositories/catalog_repository.dart';
import '../domain/repositories/checkout_repository.dart';

/// Everything the shop screens need, in one place so pages stay small.
/// Defaults are the mocks for the catalog and checkout (contract updates #2
/// and #3). Prescription uploads are real (`POST /uploads`); tests pass a
/// mock explicitly.
class ShopDependencies {
  ShopDependencies({
    CatalogRepository? catalog,
    CheckoutRepository? checkout,
    DocumentUploadRepository? uploads,
    PatientPrescriptionsRepository? prescriptions,
    this.payment = const UrlPaymentLauncher(),
  }) : catalog = catalog ?? MockCatalogRepository(),
       checkout = checkout ?? MockCheckoutRepository(),
       uploads = uploads ?? liveDocumentUploads(),
       prescriptions = prescriptions ?? MockPrescriptionsRepository();

  final CatalogRepository catalog;
  final CheckoutRepository checkout;
  final DocumentUploadRepository uploads;
  final PatientPrescriptionsRepository prescriptions;
  final PaymentLauncher payment;
}
