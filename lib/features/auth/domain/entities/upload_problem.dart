/// Why a document could not be uploaded.
enum UploadProblem {
  /// The file is empty.
  empty,

  /// Over the 5 MB limit.
  tooLarge,

  /// Not a PDF, JPEG or PNG.
  wrongType,

  /// Too many uploads for now (429).
  rateLimited,

  offline,

  /// Choosing files is not set up in this build.
  pickerUnavailable,

  /// The person did not allow the camera or photos.
  permissionDenied,

  other,
}

class UploadException implements Exception {
  const UploadException(this.problem);

  final UploadProblem problem;

  /// A sentence a person can act on.
  String get message => switch (problem) {
        UploadProblem.empty => 'That file is empty. Choose another one.',
        UploadProblem.tooLarge => 'That file is too large. The limit is 5 MB.',
        UploadProblem.wrongType =>
          'Only PDF, JPEG or PNG files can be uploaded.',
        UploadProblem.rateLimited =>
          'Too many uploads. Please try again in a little while.',
        UploadProblem.offline =>
          'Upload failed. Check your connection and try again.',
        UploadProblem.pickerUnavailable =>
          'Choosing a file is not available in this version of the app yet.',
        UploadProblem.permissionDenied =>
          'OSBRONT was not allowed to open your camera or photos. '
              'You can allow it in your phone settings, or choose another option.',
        UploadProblem.other => 'Upload failed. Please try again.',
      };

  @override
  String toString() => 'UploadException($problem)';
}
