import '../../location/domain/location.dart';

/// A town where OSBRONT has a partner pharmacy (roadmap #8), or the town a
/// patient picked (contract update #10, which adds the ids).
class Town {
  const Town({
    required this.town,
    required this.displayName,
    this.id,
    this.lga,
    this.state,
  });

  factory Town.fromJson(Map<String, dynamic> json) {
    final town = json['town'];
    final display = json['display_name'] ?? json['name'];
    final rawId = json['id'];
    final id = rawId is int ? rawId : (rawId is String ? int.tryParse(rawId) : null);
    final name = display is String && display.trim().isNotEmpty
        ? display
        : (town is String ? town : null);
    if (name == null || name.trim().isEmpty) {
      throw const FormatException('town');
    }
    return Town(
      town: town is String && town.trim().isNotEmpty ? town : name.toLowerCase(),
      displayName: name,
      id: id,
      lga: _nameOf(json['lga']),
      state: _nameOf(json['state']),
    );
  }

  /// From the shared State → LGA → Town picker.
  ///
  /// [withId] is false while the apps still send names (flag off): demo ids
  /// must never reach a real server.
  factory Town.fromChoice(PlaceChoice choice, {bool withId = true}) => Town(
        town: choice.town.name.toLowerCase(),
        displayName: choice.town.name,
        id: withId ? choice.town.id : null,
        lga: choice.lga.name,
        state: choice.state.name,
      );

  static String? _nameOf(Object? value) {
    if (value is String && value.trim().isNotEmpty) return value;
    if (value is Map && value['name'] is String) return value['name'] as String;
    return null;
  }

  /// The normalised name the server sorts by.
  final String town;

  /// The name to show.
  final String displayName;

  /// The server's id for the town (#10). Sent instead of the name when set.
  final int? id;
  final String? lga;
  final String? state;

  @override
  bool operator ==(Object other) =>
      other is Town &&
      other.town == town &&
      other.displayName == displayName &&
      other.id == id;

  @override
  int get hashCode => Object.hash(town, displayName, id);
}

/// Too many public reads from this address (429).
class CoverageRateLimited implements Exception {
  const CoverageRateLimited();
}

abstract class CoverageRepository {
  /// `GET /coverage/towns`: towns with at least one pharmacy that has
  /// something in stock. Public, no login.
  Future<List<Town>> towns();

  /// `GET /coverage/check`, by `town_id` when the town has an id and by
  /// `town` otherwise. Anything unknown is simply false.
  Future<bool> covered(Town town);
}

/// The only wording the app shows when a town is not served. The server sends
/// the same text on a refused checkout.
const String notHereYetText = 'We are not here yet. We will get here soon.';
