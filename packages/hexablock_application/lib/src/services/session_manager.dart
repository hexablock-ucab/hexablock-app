import '../ports/output/session_listener.dart';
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

  /// Attaches [output] and every app-wide listener to [session], makes it the
  /// active session, and returns its initial view.
  SessionView activate(IPlayableSession session, ISessionListener output) {
    session.addListener(output);
    for (final listener in _listeners) {
      session.addListener(listener);
    }
    _active = session;
    return session.view;
  }

  /// Whether a game session is currently active.
  bool get hasActive => _active != null;

  /// The active game session; only while [hasActive].
  IPlayableSession get active =>
      _active ?? (throw StateError('no active game session'));

  /// Closes the active session.
  void close() {
    _active = null;
  }
}
