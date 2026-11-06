import 'app_flags.dart';

/// Where the app talks to. Production unless a build says otherwise:
///
/// ```text
/// --dart-define=OSBRONT_API_BASE_URL=https://osbront-staging-backend.onrender.com
/// --dart-define=OSBRONT_STAGING=true
/// ```
class ApiConfig {
  const ApiConfig._();

  static const productionBaseUrl =
      'https://project-aegis-backend-8b7n.onrender.com';

  static const _defined = String.fromEnvironment('OSBRONT_API_BASE_URL');

  /// The base URL for this build. Throws [StateError] at start-up if the
  /// build was given an address it must not use.
  static final String baseUrl = resolve(_defined, staging: AppFlags.staging);

  /// Only `https://host[:port][/path]` is accepted: no other scheme, no
  /// credentials, no query or fragment. A staging build must name its server,
  /// so it can never quietly talk to production.
  static String resolve(String defined, {required bool staging}) {
    final candidate = defined.trim();
    if (candidate.isEmpty) {
      if (staging) {
        throw StateError(
          'A staging build must set OSBRONT_API_BASE_URL to the staging server.',
        );
      }
      return productionBaseUrl;
    }
    final uri = Uri.tryParse(candidate);
    final acceptable =
        uri != null &&
        uri.scheme == 'https' &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty &&
        !uri.hasQuery &&
        !uri.hasFragment;
    if (!acceptable) {
      throw StateError('OSBRONT_API_BASE_URL must be an https:// address.');
    }
    if (staging && _sameServer(candidate, productionBaseUrl)) {
      throw StateError('A staging build must not point at production.');
    }
    return candidate.endsWith('/')
        ? candidate.substring(0, candidate.length - 1)
        : candidate;
  }

  static bool _sameServer(String a, String b) =>
      Uri.parse(a).host.toLowerCase() == Uri.parse(b).host.toLowerCase();
}
