import 'package:hexablock_engine/hexablock_engine.dart';

/// What the player types to register or sign in (FR-11, FR-20, NFR-06, C-32).
///
/// The password is never logged or persisted.
class Credentials {
  Credentials._(this._email, this._password, this._username);

  /// Creates checked credentials for signing in with [email] and [password].
  factory Credentials.forSignIn(String email, String password) {
    final normalizedEmail = _checkEmail(email);
    _checkPassword(password);
    return Credentials._(normalizedEmail, password, '');
  }

  /// Creates checked credentials for registering with [email], [username] and
  /// [password].
  factory Credentials.forRegistration(
    String email,
    String username,
    String password,
  ) {
    final normalizedEmail = _checkEmail(email);
    final normalizedUsername = _checkUsername(username);
    _checkPassword(password);
    return Credentials._(normalizedEmail, password, normalizedUsername);
  }

  static final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final RegExp _usernamePattern = RegExp(r'^[A-Za-z0-9_]{3,30}$');

  /// Minimum password length per OWASP ASVS (NFR-06b).
  static const int minPasswordLength = 12;

  /// Maximum password length per OWASP ASVS (NFR-06b).
  static const int maxPasswordLength = 128;

  final String _email;
  final String _password;
  final String _username;

  /// The normalized email address.
  String get email => _email;

  /// The raw password supplied by the player.
  String get password => _password;

  /// The leaderboard display name, or empty for sign-in credentials.
  String get username => _username;

  static String _checkEmail(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty ||
        trimmed.length > 254 ||
        !_emailPattern.hasMatch(trimmed)) {
      throw InvalidValueError('email must be a valid address', 'email');
    }
    return trimmed;
  }

  static String _checkUsername(String raw) {
    final trimmed = raw.trim();
    if (!_usernamePattern.hasMatch(trimmed)) {
      throw InvalidValueError(
        'username must be 3 to 30 letters, digits or underscores',
        'username',
      );
    }
    return trimmed;
  }

  static void _checkPassword(String password) {
    if (password.length < minPasswordLength ||
        password.length > maxPasswordLength) {
      throw InvalidValueError(
        'password must be between $minPasswordLength and '
            '$maxPasswordLength characters',
        'password',
      );
    }
  }

  @override
  String toString() => 'Credentials(email: $_email, username: $_username)';
}
