import 'package:hexablock_engine/hexablock_engine.dart';

import 'progress_owner.dart';

/// A signed-in session: the user, the bearer token and when it expires
/// (ADR-0009 §5). Only layer 2 and the gateways see it.
class AuthSession {
  /// Creates a signed-in session; [userId], [username] and [accessToken] must
  /// be non-empty (`auth-field`) and [expiresAt] in UTC (`auth-utc`).
  AuthSession(
    String userId,
    String username,
    String accessToken,
    DateTime expiresAt,
  ) : _userId = userId,
      _username = username,
      _accessToken = accessToken,
      _expiresAt = expiresAt {
    if (userId.isEmpty || username.isEmpty || accessToken.isEmpty) {
      throw InvalidValueError(
        'auth session fields must be non-empty',
        'auth-field',
      );
    }
    if (!expiresAt.isUtc) {
      throw InvalidValueError(
        'auth session expiry $expiresAt is not in UTC',
        'auth-utc',
      );
    }
  }

  final String _userId;
  final String _username;
  final String _accessToken;
  final DateTime _expiresAt;

  /// The account id.
  String get userId => _userId;

  /// The player's display name.
  String get username => _username;

  /// The bearer token issued by the API.
  String get accessToken => _accessToken;

  /// When the token expires, in UTC.
  DateTime get expiresAt => _expiresAt;

  /// Whether the session is still valid at [now].
  bool isValidAt(DateTime now) => now.isBefore(_expiresAt);

  /// The account owner of local progress for this session.
  ProgressOwner get owner => ProgressOwner.account(_userId);
}
