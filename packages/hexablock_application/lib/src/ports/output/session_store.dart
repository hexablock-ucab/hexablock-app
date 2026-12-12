import '../../session/auth_session.dart';

/// Secure storage of the signed-in session (ADR-0009 §1, ADR-0012).
abstract interface class ISessionStore {
  /// Whether a session is currently stored.
  Future<bool> hasSession();

  /// The stored session; only while [hasSession].
  Future<AuthSession> current();

  /// Stores [session].
  Future<void> keep(AuthSession session);

  /// Removes any stored session.
  Future<void> clear();
}
