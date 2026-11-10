import 'package:flutter/material.dart';

import '../../data/location_repository_impl.dart';
import '../../data/mock_location_repository.dart';
import '../../domain/location.dart';
import '../widgets/location_picker.dart';
import '../../../../core/config/app_flags.dart';
import '../../../../core/network/api_client.dart';

/// Full-screen picker. Pops with the [PlaceChoice], or null if backed out.
class LocationPickerPage extends StatelessWidget {
  const LocationPickerPage({
    required this.repository,
    this.mode = NotListedMode.patient,
    this.requests,
    this.title = 'Where are you?',
    super.key,
  });

  final LocationRepository repository;
  final NotListedMode mode;
  final TownRequestRepository? requests;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: LocationPicker(
          repository: repository,
          mode: mode,
          requests: requests,
          onPicked: (choice) => Navigator.of(context).pop(choice),
        ),
      ),
    );
  }
}

/// The repository the app uses: the real endpoints when `OSBRONT_TOWN_IDS`
/// is on (Chat A has marked #10 LIVE), demo places otherwise.
LocationRepository defaultLocationRepository() => AppFlags.townIds
    ? LocationRepositoryImpl(ApiClient())
    : MockLocationRepository();

/// The "town not listed" request has no endpoint yet. While the flag is on
/// this refuses honestly, so nobody is told a request was sent when it was
/// not. With the flag off it is the demo recorder.
TownRequestRepository defaultTownRequestRepository() => AppFlags.townIds
    ? const UnavailableTownRequestRepository()
    : MockTownRequestRepository();

class UnavailableTownRequestRepository implements TownRequestRepository {
  const UnavailableTownRequestRepository();

  @override
  Future<void> request({required int lgaId, required String name}) =>
      Future.error(StateError('No endpoint for town requests yet'));
}
