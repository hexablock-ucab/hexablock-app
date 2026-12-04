import 'package:hexablock_engine/hexablock_engine.dart';

import '../ports/output/session_store.dart';
import '../session/auth_session.dart';
import '../session/progress_owner.dart';

/// Identifies the active player for every use case that needs it (ADR-0009 §5).
///
/// A stored session counts only while its token is valid at the clock's time;
/// an expired session is forgotten and falls back to the guest owner.
class CurrentPlayer {
  /// Creates the service over [sessions] and [clock].
  CurrentPlayer(ISessionStore sessions, IClock clock)
    : _sessions = sessions,
      _clock = clock;

  final ISessionStore _sessions;
  final IClock _clock;

  /// Whether a valid, non-expired session is currently stored.
  Future<bool> isSignedIn() async {
    if (!await _sessions.hasSession()) {
      return false;
    }
    final stored = await _sessions.current();
    if (!stored.isValidAt(_clock.now)) {
      await _sessions.clear();
      return false;
    }
    return true;
  }

  /// The progress owner: the signed-in account or the guest.
  Future<ProgressOwner> owner() async {
    if (await isSignedIn()) {
      return (await _sessions.current()).owner;
    }
    return ProgressOwner.guest();
  }

  /// The current valid session; only while [isSignedIn].
  Future<AuthSession> session() async {
    if (!await isSignedIn()) {
      throw StateError('no signed-in session');
    }
    return _sessions.current();
  }

  /// Stores [session].
  Future<void> keep(AuthSession session) => _sessions.keep(session);

  /// Clears any stored session.
  Future<void> forget() => _sessions.clear();
}
