import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/entities/courier_job.dart';
import '../../domain/repositories/courier_jobs_repository.dart';

/// The live rider job board (Chat A, 11 Nov).
///
/// The board lists carry no patient, no street address and no medicine names.
/// The delivery address is read with `GET /orders/{id}` only for a job this
/// rider already started, which is the only time the server returns it.
class CourierJobsRepositoryImpl implements CourierJobsRepository {
  CourierJobsRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  Dio get _dio => _apiClient.dio;

  @override
  Future<CourierJobsSnapshot> getJobs() async {
    final results = await Future.wait([
      _list('/courier/jobs'),
      _list('/courier/deliveries'),
    ]);
    final active = <CourierJob>[];
    for (final job in results[1]) {
      active.add(job.isStarted ? await _withAddress(job) : job);
    }
    return CourierJobsSnapshot(available: results[0], active: active);
  }

  Future<List<CourierJob>> _list(String path) async {
    final response = await _dio.get<Object?>(path);
    final data = response.data;
    if (data is! List) return const [];
    return [
      for (final item in data)
        if (item is Map<String, dynamic>) ..._tryJob(item),
    ];
  }

  static List<CourierJob> _tryJob(Map<String, dynamic> json) {
    final id = json['order_id'];
    final status = json['status'];
    if (id is! int || status is! String) return const [];
    final pickup = json['pickup'];
    final name = pickup is Map<String, dynamic> ? pickup['name'] : null;
    final earning = json['earning_kobo'];
    final town = json['delivery_town'];
    return [
      CourierJob(
        id: id,
        summary: 'Medicine order',
        status: status,
        pharmacyName: name is String ? name : null,
        earningKobo: earning is int ? earning : null,
        deliveryTown: town is String ? town : null,
      ),
    ];
  }

  /// The address is optional: if the read fails the job is still shown.
  Future<CourierJob> _withAddress(CourierJob job) async {
    try {
      final response = await _dio.get<Object?>('/orders/${job.id}');
      final data = response.data;
      final address = data is Map<String, dynamic> ? data['delivery_address'] : null;
      if (address is! String || address.isEmpty) return job;
      return CourierJob(
        id: job.id,
        summary: job.summary,
        status: job.status,
        pharmacyName: job.pharmacyName,
        deliveryAddress: address,
        earningKobo: job.earningKobo,
        isEmergency: job.isEmergency,
        deliveryTown: job.deliveryTown,
      );
    } on DioException {
      return job;
    }
  }

  @override
  Future<void> acceptJob(int orderId) =>
      _post('/orders/$orderId/accept', onConflict: () => const CourierJobGone());

  @override
  Future<void> startDelivery(int orderId) => _post(
        '/orders/$orderId/start-delivery',
        onConflict: () => const CourierJobGone(),
      );

  @override
  Future<void> completeDelivery(
    int orderId, {
    required String deliveryCode,
  }) =>
      _post(
        '/orders/$orderId/complete-delivery',
        body: {'delivery_code': deliveryCode},
        onBadRequest: () => const WrongDeliveryCode(),
        onConflict: () => const DeliveryCodeLocked(),
      );

  @override
  Future<void> reportFailed(
    int orderId, {
    required FailureReason reason,
    required bool calledPatient,
    String? note,
  }) {
    final text = note?.trim();
    return _post(
      '/orders/$orderId/delivery-failed',
      body: {
        'reason': reason.wire,
        'called_patient': calledPatient,
        if (text != null && text.isNotEmpty) 'note': text,
      },
      onConflict: () => const CourierJobGone(),
    );
  }

  Future<void> _post(
    String path, {
    Map<String, Object?>? body,
    Exception Function()? onBadRequest,
    Exception Function()? onConflict,
  }) async {
    try {
      await _dio.post<Object?>(path, data: body);
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 400 && onBadRequest != null) throw onBadRequest();
      if (status == 409 && onConflict != null) throw onConflict();
      rethrow;
    }
  }
}
