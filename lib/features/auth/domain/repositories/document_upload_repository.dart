import '../entities/uploaded_document.dart';

/// Lets an applicant choose a file and upload it.
///
/// Production uses `ApiDocumentUploadRepository` (`POST /uploads`).
/// `MockDocumentUploadRepository` is for tests and demos only.
abstract class DocumentUploadRepository {
  /// Opens the file chooser and uploads the choice.
  ///
  /// [kind] names what is being uploaded, for example `government_id`.
  /// Returns null when the person cancels.
  Future<UploadedDocument?> pickAndUpload({required String kind});
}
