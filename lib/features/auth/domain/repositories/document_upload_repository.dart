import '../entities/uploaded_document.dart';

/// Lets an applicant choose a file and upload it.
///
/// The real implementation will use `POST /uploads` once that endpoint is
/// live. Until then [MockDocumentUploadRepository] stands in.
abstract class DocumentUploadRepository {
  /// Opens the file chooser and uploads the choice.
  ///
  /// [kind] names what is being uploaded, for example `government_id`.
  /// Returns null when the person cancels.
  Future<UploadedDocument?> pickAndUpload({required String kind});
}
