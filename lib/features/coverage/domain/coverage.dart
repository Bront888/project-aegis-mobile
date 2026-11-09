/// A town where OSBRONT has a partner pharmacy (roadmap #8).
class Town {
  const Town({required this.town, required this.displayName});

  factory Town.fromJson(Map<String, dynamic> json) {
    final town = json['town'];
    final display = json['display_name'];
    if (town is! String || town.trim().isEmpty) {
      throw const FormatException('town');
    }
    return Town(
      town: town,
      displayName: display is String && display.trim().isNotEmpty ? display : town,
    );
  }

  /// The normalised name the server sorts by.
  final String town;

  /// The name to show and to send back.
  final String displayName;

  @override
  bool operator ==(Object other) =>
      other is Town && other.town == town && other.displayName == displayName;

  @override
  int get hashCode => Object.hash(town, displayName);
}

/// Too many public reads from this address (429).
class CoverageRateLimited implements Exception {
  const CoverageRateLimited();
}

abstract class CoverageRepository {
  /// `GET /coverage/towns`: towns with at least one pharmacy that has
  /// something in stock. Public, no login.
  Future<List<Town>> towns();

  /// `GET /coverage/check?town=`. Anything unknown is simply false.
  Future<bool> covered(String town);
}

/// The only wording the app shows when a town is not served. The server sends
/// the same text on a refused checkout.
const String notHereYetText = 'We are not here yet. We will get here soon.';
