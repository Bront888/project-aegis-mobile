import '../../domain/entities/patient_care_update.dart';

class PatientCareUpdateModel extends PatientCareUpdate {
  const PatientCareUpdateModel({
    required super.id,
    required super.title,
    required super.message,
    required super.createdAt,
  });

  factory PatientCareUpdateModel.fromJson(Map<String, dynamic> json) {
    return PatientCareUpdateModel(
      id: json['id'] as int,
      title: json['title'] as String,
      message: json['message'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
