/// Build-time switches. Set with `--dart-define=NAME=true`.
class AppFlags {
  const AppFlags._();

  /// True on staging builds only. A contract whose text is the
  /// "DRAFT, NOT FOR SIGNING" placeholder can be signed only when this is set,
  /// so a real partner can never sign unreviewed wording in a production build.
  static const bool staging = bool.fromEnvironment('OSBRONT_STAGING');

  /// Demo builds only: the shop and pharmacist inventory use sample data
  /// instead of the live API, and every screen shows a "Demo data" label.
  /// Never set in a production build.
  static const bool mocks = bool.fromEnvironment('OSBRONT_MOCKS');

  /// Phone number sign-in next to email (contract update #9, A). Off until the
  /// backend marks it LIVE, because a server without it would reject the
  /// request. Set `--dart-define=OSBRONT_PHONE_AUTH=true` on staging to try it.
  /// Contract update #10: use the real State → LGA → Town endpoints and send
  /// ids instead of town names. Off until Chat A marks #10 LIVE on staging.
  /// While off, the picker lists demo places and only names are sent.
  static const bool townIds = bool.fromEnvironment('OSBRONT_TOWN_IDS');

  static const bool phoneAuth = bool.fromEnvironment('OSBRONT_PHONE_AUTH');

  /// Live rider tracking and rider location sharing (contract update #9, B).
  /// Off until the backend marks it LIVE.
  static const bool liveTracking = bool.fromEnvironment('OSBRONT_LIVE_TRACKING');

  /// Map style URL for the rider tracking map (contract update #9, B). OSBRONT
  /// hosts its own OpenStreetMap file, so there is no third-party map key. Empty
  /// means "no map yet": the tracking card shows a placeholder.
  static const String mapStyleUrl = String.fromEnvironment('OSBRONT_MAP_STYLE_URL');

  /// Only an https style URL is ever used.
  static bool get hasMap => mapStyleUrl.startsWith('https://');
}
