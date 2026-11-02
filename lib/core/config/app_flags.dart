/// Build-time switches. Set with `--dart-define=NAME=true`.
class AppFlags {
  const AppFlags._();

  /// True on staging builds only. A contract whose text is the
  /// "DRAFT, NOT FOR SIGNING" placeholder can be signed only when this is set,
  /// so a real partner can never sign unreviewed wording in a production build.
  static const bool staging = bool.fromEnvironment('OSBRONT_STAGING');
}
