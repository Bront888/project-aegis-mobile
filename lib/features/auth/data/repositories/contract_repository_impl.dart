import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/partner_contract.dart';
import '../../domain/repositories/contract_repository.dart';

class ContractRepositoryImpl implements ContractRepository {
  ContractRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<PartnerContract> getCurrent(String role) async {
    try {
      final response = await _apiClient.dio.get<Object?>(
        '/contracts/current',
        queryParameters: {'role': role},
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) {
        throw const ContractException(ContractProblem.other);
      }
      return PartnerContract.fromJson(data);
    } on ContractException {
      rethrow;
    } on FormatException {
      throw const ContractException(ContractProblem.other);
    } on DioException catch (error) {
      throw ContractException(problemFor(error, reading: true));
    }
  }

  @override
  Future<ContractSignature> sign({
    required int contractId,
    required String signedName,
  }) async {
    try {
      final response = await _apiClient.dio.post<Object?>(
        '/contracts/$contractId/sign',
        data: {'signed_name': signedName.trim(), 'agree': true},
      );
      final data = response.data;
      return data is Map<String, dynamic>
          ? ContractSignature.fromJson(data)
          : const ContractSignature();
    } on DioException catch (error) {
      // 409 "already signed for this version" means the goal is reached.
      if (isAlreadySigned(error)) return const ContractSignature();
      throw ContractException(problemFor(error, reading: false));
    }
  }

  /// 409 whose detail says the contract is already signed.
  static bool isAlreadySigned(DioException error) {
    if (error.response?.statusCode != 409) return false;
    final data = error.response?.data;
    final detail = data is Map ? data['detail'] : null;
    return detail is String && detail.toLowerCase().contains('already');
  }

  static String _detail(DioException error) {
    final data = error.response?.data;
    final detail = data is Map ? data['detail'] : null;
    return detail is String ? detail : '';
  }

  static ContractProblem problemFor(DioException error, {required bool reading}) {
    switch (error.response?.statusCode) {
      case 404:
      case 410:
        return reading ? ContractProblem.notReady : ContractProblem.contractChanged;
      case 409:
        // Live wording (contract update #7): "This contract version is no
        // longer current", "This contract is a draft and cannot be signed",
        // and a 409 when the application is not pending any more.
        final detail = _detail(error).toLowerCase();
        if (detail.contains('draft')) return ContractProblem.draft;
        if (detail.contains('pending')) return ContractProblem.other;
        return ContractProblem.contractChanged;
      case 422:
        return ContractProblem.nameMismatch;
      case 429:
        return ContractProblem.rateLimited;
    }
    switch (error.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return ContractProblem.offline;
      default:
        return ContractProblem.other;
    }
  }
}
