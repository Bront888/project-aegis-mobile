import '../../domain/entities/uploaded_document.dart';
import '../../domain/repositories/document_upload_repository.dart';

/// For tests and demos only: it uploads nothing and returns a placeholder
/// `mock-upload://` reference. No production screen uses it by default; it
/// must be passed in explicitly.
class MockDocumentUploadRepository implements DocumentUploadRepository {
  const MockDocumentUploadRepository({
    this.delay = const Duration(milliseconds: 900),
  });

  final Duration delay;

  @override
  Future<UploadedDocument?> pickAndUpload({required String kind}) async {
    await Future<void>.delayed(delay);
    final stamp = DateTime.now().millisecondsSinceEpoch;
    return UploadedDocument(
      reference: 'mock-upload://$kind/$stamp',
      fileName: '$kind-$stamp.jpg',
    );
  }
}
