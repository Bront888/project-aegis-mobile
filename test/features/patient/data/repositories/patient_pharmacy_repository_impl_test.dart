import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:project_aegis_mobile/core/network/api_client.dart';
import 'package:project_aegis_mobile/features/patient/data/repositories/patient_pharmacy_repository_impl.dart';

void main() {
  test('retrieves pharmacies from the pharmacies endpoint', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          expect(options.path, '/pharmacies');
          handler.resolve(
            Response<List<dynamic>>(
              requestOptions: options,
              data: [
                <String, dynamic>{
                  'id': 1,
                  'name': 'HealthPlus Pharmacy',
                  'city': 'Lagos',
                },
              ],
            ),
          );
        },
      ),
    );

    final repository = PatientPharmacyRepositoryImpl(ApiClient(client: dio));
    final pharmacies = await repository.getPharmacies();

    expect(pharmacies, hasLength(1));
    expect(pharmacies.single.id, 1);
    expect(pharmacies.single.name, 'HealthPlus Pharmacy');
    expect(pharmacies.single.city, 'Lagos');
  });

  test('rejects an invalid pharmacies response', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response<Map<String, dynamic>>(
              requestOptions: options,
              data: <String, dynamic>{'invalid': true},
            ),
          );
        },
      ),
    );

    final repository = PatientPharmacyRepositoryImpl(ApiClient(client: dio));

    expect(repository.getPharmacies(), throwsA(isA<FormatException>()));
  });
}
