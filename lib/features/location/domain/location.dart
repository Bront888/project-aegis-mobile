/// One entry in a State, LGA or Town list: an id and the name to show.
class PlaceOption {
  const PlaceOption({required this.id, required this.name});

  /// Reads `{id, name}`. Anything else is rejected so a bad item never shows.
  factory PlaceOption.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final id = rawId is int ? rawId : (rawId is String ? int.tryParse(rawId) : null);
    final name = json['name'];
    if (id == null || name is! String || name.trim().isEmpty) {
      throw const FormatException('place');
    }
    return PlaceOption(id: id, name: name.trim());
  }

  final int id;
  final String name;

  @override
  bool operator ==(Object other) =>
      other is PlaceOption && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

/// A full choice: state, LGA and town. The server only ever gets the ids.
class PlaceChoice {
  const PlaceChoice({
    required this.state,
    required this.lga,
    required this.town,
  });

  final PlaceOption state;
  final PlaceOption lga;
  final PlaceOption town;

  /// "Gboko, Gboko, Benue", for showing back to the person.
  String get label => '${town.name}, ${lga.name}, ${state.name}';

  /// The three ids a registration or profile update carries.
  Map<String, int> toIds() => {
        'state_id': state.id,
        'lga_id': lga.id,
        'town_id': town.id,
      };

  @override
  bool operator ==(Object other) =>
      other is PlaceChoice &&
      other.state == state &&
      other.lga == lga &&
      other.town == town;

  @override
  int get hashCode => Object.hash(state, lga, town);
}

/// Too many public reads from this address (429).
class LocationRateLimited implements Exception {
  const LocationRateLimited();
}

/// Contract update #10, section 2. Public reads, no login. Names and ids only.
abstract class LocationRepository {
  Future<List<PlaceOption>> states();
  Future<List<PlaceOption>> lgas(int stateId);
  Future<List<PlaceOption>> towns(int lgaId, {String search = ''});
}

/// Longest town name a person may type in a "town not listed" request.
const int maxRequestedTownLength = 80;

/// Same rule as the server's town names: 2 to 80 characters, Latin letters
/// with accents, digits, spaces and `- . '`.
bool isValidRequestedTown(String value) {
  final text = value.trim();
  if (text.length < 2 || text.length > maxRequestedTownLength) return false;
  return RegExp(r"^[A-Za-zÀ-ɏ0-9 .'\-]+$").hasMatch(text);
}

/// "My town isn't listed" from a pharmacist or courier: a request an admin
/// reviews. It is never used for orders or coverage.
abstract class TownRequestRepository {
  Future<void> request({required int lgaId, required String name});
}

/// Who is asking, which decides what "town not listed" does.
enum NotListedMode {
  /// A patient: the fixed "not here yet" message and nothing is collected.
  patient,

  /// A pharmacist or courier: send a request to the admins.
  partner,
}

/// Credit required by the OpenStreetMap licence (ODbL).
const String osmCredit =
    '© OpenStreetMap contributors · Boundaries: GRID3, CC BY 4.0';
