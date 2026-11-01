import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/prescription.dart';
import '../../domain/repositories/prescription_repository.dart';
import '../models/prescription_model.dart';

class PrescriptionRepositoryImpl implements PrescriptionRepository {
  PrescriptionRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<Prescription?> getForOrder(int orderId) async {
    try {
      final response = await _apiClient.dio.get(
        '/prescriptions/order/$orderId',
      );
      final data = response.data;

      if (data is! Map<String, dynamic>) {
        throw const FormatException('Invalid prescription response');
      }

      return PrescriptionModel.fromJson(data);
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) {
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<Prescription> review(
    int prescriptionId,
    String status, {
    String? reviewNotes,
  }) async {
    final response = await _apiClient.dio.post(
      '/prescriptions/$prescriptionId/review',
      data: <String, dynamic>{
        'status': status,
        if (reviewNotes != null && reviewNotes.trim().isNotEmpty)
          'review_notes': reviewNotes.trim(),
      },
    );
    final data = response.data;

    if (data is! Map<String, dynamic>) {
      throw const FormatException('Invalid prescription review response');
    }

    return PrescriptionModel.fromJson(data);
  }
}
