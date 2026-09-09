import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/patient_prescription.dart';
import '../../domain/repositories/patient_prescriptions_repository.dart';
import '../models/patient_prescription_model.dart';

class PatientPrescriptionsRepositoryImpl
    implements PatientPrescriptionsRepository {
  PatientPrescriptionsRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<PatientPrescription?> getForOrder(int orderId) async {
    try {
      final response = await _apiClient.dio.get(
        '/orders/$orderId/prescription',
      );
      return PatientPrescriptionModel.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<PatientPrescription> submit({
    required int orderId,
    required String documentReference,
  }) async {
    final response = await _apiClient.dio.post(
      '/prescriptions',
      data: {
        'order_id': orderId,
        'document_reference': documentReference,
      },
    );
    return PatientPrescriptionModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  }
}
