import '../../../core/network/api_client.dart';
import '../data/repositories/api_document_upload_repository.dart';
import '../data/repositories/device_file_picker.dart';
import '../domain/repositories/document_upload_repository.dart';
import 'widgets/pick_source_sheet.dart';

/// The upload service every production screen uses by default: the device's
/// own pickers and `POST /uploads`. The mock is for tests and demos only and
/// must be passed in explicitly.
DocumentUploadRepository liveDocumentUploads({ApiClient? apiClient}) =>
    ApiDocumentUploadRepository(
      apiClient ?? ApiClient(),
      DeviceFilePicker(chooseSource: choosePickSourceFromApp),
    );
