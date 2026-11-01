/// A document the applicant attached during sign-up (ID, licence, photo).
///
/// [reference] is the value sent to the registration API. It is a file id or
/// URL issued by the upload service.
class UploadedDocument {
  const UploadedDocument({
    required this.reference,
    required this.fileName,
  });

  final String reference;
  final String fileName;
}
