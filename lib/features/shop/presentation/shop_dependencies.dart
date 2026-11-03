import '../../auth/data/repositories/mock_document_upload_repository.dart';
import '../../auth/domain/repositories/document_upload_repository.dart';
import '../../patient/domain/repositories/patient_prescriptions_repository.dart';
import '../data/mock_prescriptions_repository.dart';
import '../data/mock_shop_repositories.dart';
import '../domain/payment_launcher.dart';
import '../domain/repositories/catalog_repository.dart';
import '../domain/repositories/checkout_repository.dart';

/// Everything the shop screens need, in one place so pages stay small.
/// Defaults are the mocks: the catalog and checkout endpoints are PLANNED,
/// not live (contract updates #2 and #3).
class ShopDependencies {
  ShopDependencies({
    CatalogRepository? catalog,
    CheckoutRepository? checkout,
    DocumentUploadRepository? uploads,
    PatientPrescriptionsRepository? prescriptions,
    this.payment = const UnconnectedPaymentLauncher(),
  }) : catalog = catalog ?? MockCatalogRepository(),
       checkout = checkout ?? MockCheckoutRepository(),
       uploads = uploads ?? const MockDocumentUploadRepository(),
       prescriptions = prescriptions ?? MockPrescriptionsRepository();

  final CatalogRepository catalog;
  final CheckoutRepository checkout;
  final DocumentUploadRepository uploads;
  final PatientPrescriptionsRepository prescriptions;
  final PaymentLauncher payment;
}
