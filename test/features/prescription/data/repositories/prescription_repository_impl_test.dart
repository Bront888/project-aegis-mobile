import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/core/network/api_client.dart';
import 'package:project_aegis_mobile/features/prescription/data/repositories/prescription_repository_impl.dart';

void main() {
  test('retrieves a prescription for an order', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.path, '/prescriptions/order/7');
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              data: <String, dynamic>{
                'id': 4,
                'patient_id': 9,
                'order_id': 7,
                'document_reference': 'prescriptions/7.pdf',
                'status': 'pending_review',
                'submitted_at': '2026-09-22T10:00:00Z',
                'reviewed_at': null,
                'reviewed_by': null,
                'review_notes': null,
              },
            ),
          );
        },
      ),
    );

    final repository = PrescriptionRepositoryImpl(ApiClient(client: dio));
    final prescription = await repository.getForOrder(7);

    expect(prescription, isNotNull);
    expect(prescription!.id, 4);
    expect(prescription.orderId, 7);
    expect(prescription.status, 'pending_review');
  });

  test('treats a missing prescription as absent', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.reject(
            DioException(
              requestOptions: options,
              response: Response(
                requestOptions: options,
                statusCode: 404,
              ),
            ),
          );
        },
      ),
    );

    final repository = PrescriptionRepositoryImpl(ApiClient(client: dio));

    expect(await repository.getForOrder(7), isNull);
  });

  test('submits a prescription review', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.path, '/prescriptions/4/review');
          expect(
            options.data,
            <String, dynamic>{
              'status': 'rejected',
              'review_notes': 'Document could not be verified.',
            },
          );
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              data: <String, dynamic>{
                'id': 4,
                'patient_id': 9,
                'order_id': 7,
                'document_reference': 'prescriptions/7.pdf',
                'status': 'rejected',
                'submitted_at': '2026-09-22T10:00:00Z',
                'reviewed_at': '2026-09-22T10:05:00Z',
                'reviewed_by': 12,
                'review_notes': 'Document could not be verified.',
              },
            ),
          );
        },
      ),
    );

    final repository = PrescriptionRepositoryImpl(ApiClient(client: dio));
    final prescription = await repository.review(
      4,
      'rejected',
      reviewNotes: 'Document could not be verified.',
    );

    expect(prescription.status, 'rejected');
    expect(prescription.reviewedBy, 12);
    expect(prescription.reviewNotes, 'Document could not be verified.');
  });
}
