import '../../../core/network/api_client.dart';
import '../domain/location.dart';

/// `POST /locations/town-requests` for signed-in pharmacists and couriers.
/// Only the LGA id and the typed name are sent. The server never uses the name
/// for orders or coverage; an admin adds the real town.
class TownRequestRepositoryImpl implements TownRequestRepository {
  TownRequestRepositoryImpl(this._apiClient);

  final ApiClient _apiClient;

  @override
  Future<void> request({required int lgaId, required String name}) async {
    await _apiClient.dio.post<Object?>(
      '/locations/town-requests',
      data: {'lga_id': lgaId, 'name': name.trim()},
    );
  }
}
