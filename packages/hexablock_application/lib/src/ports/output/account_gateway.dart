import '../../session/auth_session.dart';
import '../../session/credentials.dart';

/// Output port for remote account registration and sign-in (`POST /auth/register`
/// and `POST /auth/login`; FR-11, FR-20, NFR-02).
abstract interface class IAccountGateway {
  /// Registers a new player account and returns its signed-in session.
  Future<AuthSession> register(Credentials credentials);

  /// Authenticates an existing account and returns its signed-in session.
  Future<AuthSession> signIn(Credentials credentials);
}
