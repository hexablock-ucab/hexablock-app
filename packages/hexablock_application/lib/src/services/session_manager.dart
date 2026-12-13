import '../ports/output/session_listener.dart';
import '../session/progress_owner.dart';
import '../session/session_view.dart';
import '../variants/playable_session.dart';

/// Holds the single active game session (GoF Singleton by single-scope
/// dependency injection; assignment §3.3).
///
/// The composition root creates one instance and injects it into every
/// gameplay use case; there is no static accessor.
class SessionManager {
  /// Creates a session manager with app-wide [listeners] (such as audio)
  /// attached to every activated session.
  SessionManager([List<ISessionListener> listeners = const []])
    : _listeners = List.unmodifiable(listeners);

  final List<ISessionListener> _listeners;
  IPlayableSession? _active;
  ProgressOwner _owner = ProgressOwner.guest();
  bool _isResumed = false;

  /// Attaches [output] and every app-wide listener to [session], makes it the
  /// active session of [owner], and returns its initial view. [isResumed]
  /// tells that it comes from a saved game.
  SessionView activate(
    IPlayableSession session,
    ProgressOwner owner,
    ISessionListener output, {
    bool isResumed = false,
  }) {
    session.addListener(output);
    for (final listener in _listeners) {
      session.addListener(listener);
    }
    _active = session;
    _owner = owner;
    _isResumed = isResumed;
    return session.view;
  }

  /// Whether a game session is currently active.
  bool get hasActive => _active != null;

  /// The active game session; only while [hasActive].
  IPlayableSession get active =>
      _active ?? (throw StateError('no active game session'));

  /// Whether the active game has a move of the player, made now or before it
  /// was saved; only while [hasActive].
  ///
  /// A game without one is not in progress: it is not saved and Continue does
  /// not offer it (FR-16, FR-19).
  bool get hasProgress => _isResumed || active.hasMoves;

  /// Who opened the active session; only while [hasActive].
  ///
  /// It stays the same when another account signs in during the game, so the
  /// saved game never changes hands (ADR-0009 §6).
  ProgressOwner get owner =>
      hasActive ? _owner : (throw StateError('no active game session'));

  /// Closes the active session.
  void close() {
    _active = null;
  }
}
