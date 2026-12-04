import 'dart:convert';

import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import 'secure_storage.dart';

/// Layer 3 implementation of [ISessionStore] over [ISecureStorage] (ADR-0009,
/// ADR-0012).
class SecureSessionStore implements ISessionStore {
  /// Creates the session store over [storage].
  SecureSessionStore(ISecureStorage storage) : _storage = storage;

  static const String _key = 'auth.session';

  final ISecureStorage _storage;

  @override
  Future<bool> hasSession() => _storage.contains(_key);

  @override
  Future<AuthSession> current() async {
    if (!await hasSession()) {
      throw StateError('no signed-in session is stored');
    }
    final raw = await _storage.read(_key);
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException catch (e) {
      throw InvalidValueError(
        'stored auth session is not valid JSON: ${e.message}',
        'auth-field',
      );
    }
    if (decoded is! Map<String, Object?>) {
      throw InvalidValueError(
        'stored auth session must be a JSON object',
        'auth-field',
      );
    }
    final userId = decoded['userId'];
    final username = decoded['username'];
    final accessToken = decoded['accessToken'];
    final expiresAtRaw = decoded['expiresAt'];
    if (userId is! String ||
        username is! String ||
        accessToken is! String ||
        expiresAtRaw is! String) {
      throw InvalidValueError(
        'stored auth session fields must be strings',
        'auth-field',
      );
    }
    final DateTime expiresAt;
    try {
      expiresAt = DateTime.parse(expiresAtRaw);
    } on FormatException catch (e) {
      throw InvalidValueError(
        'stored auth session expiry is invalid: ${e.message}',
        'auth-utc',
      );
    }
    return AuthSession(userId, username, accessToken, expiresAt);
  }

  @override
  Future<void> keep(AuthSession session) => _storage.write(
    _key,
    jsonEncode({
      'userId': session.userId,
      'username': session.username,
      'accessToken': session.accessToken,
      'expiresAt': session.expiresAt.toIso8601String(),
    }),
  );

  @override
  Future<void> clear() => _storage.delete(_key);
}
