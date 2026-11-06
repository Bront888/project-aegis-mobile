import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/features/auth/data/repositories/api_document_upload_repository.dart';
import 'package:project_aegis_mobile/features/auth/data/repositories/mock_document_upload_repository.dart';
import 'package:project_aegis_mobile/features/auth/presentation/live_document_uploads.dart';
import 'package:project_aegis_mobile/features/auth/presentation/pages/courier_signup_page.dart';
import 'package:project_aegis_mobile/features/auth/presentation/pages/pharmacist_signup_page.dart';
import 'package:project_aegis_mobile/features/shop/presentation/shop_dependencies.dart';

void main() {
  test('production uploads are real, never the mock', () {
    expect(liveDocumentUploads(), isA<ApiDocumentUploadRepository>());
    expect(ShopDependencies().uploads, isA<ApiDocumentUploadRepository>());
  });

  test('sign-up pages use real uploads unless a mock is passed in', () {
    expect(const PharmacistSignupPage().uploads, isNull);
    expect(const CourierSignupPage().uploads, isNull);

    const mock = MockDocumentUploadRepository(delay: Duration.zero);
    expect(const PharmacistSignupPage(uploads: mock).uploads, same(mock));
    expect(const CourierSignupPage(uploads: mock).uploads, same(mock));
  });
}
