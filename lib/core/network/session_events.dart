import 'dart:async';

/// App-wide signal raised when the backend rejects the stored session
/// (for example an expired or revoked access token).
///
/// The network layer raises it, and [AuthGate] listens for it so the user is
/// sent back to sign-in from any screen, without every page handling 401s.
class SessionEvents {
  SessionEvents();

  /// Shared instance used by the production [ApiClient] and [AuthGate].
  static final SessionEvents instance = SessionEvents();

  final StreamController<void> _expired = StreamController<void>.broadcast();

  final StreamController<void> _verification =
      StreamController<void>.broadcast();

  Stream<void> get onSessionExpired => _expired.stream;

  /// Raised when a pharmacist or courier calls a protected endpoint before
  /// being verified. The app shows the review screen; it never signs out.
  Stream<void> get onVerificationRequired => _verification.stream;

  void notifyVerificationRequired() {
    if (!_verification.isClosed) _verification.add(null);
  }

  void notifySessionExpired() {
    if (!_expired.isClosed) _expired.add(null);
  }
}
