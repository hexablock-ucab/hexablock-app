import 'session_view.dart';

/// The answer of a use case that opens a game (start, continue, retry, next
/// level): whether the level is locked (LEVEL-1) and, when open, its first
/// view.
class StartResult {
  /// A started game with its first [view].
  const StartResult.started(SessionView view) : _isLocked = false, _view = view;

  /// A locked level: no session was started.
  const StartResult.locked() : _isLocked = true, _view = null;

  final bool _isLocked;
  final SessionView? _view;

  /// Whether the requested level is locked.
  bool get isLocked => _isLocked;

  /// The first view of the started game; only when [isLocked] is false.
  SessionView get view {
    final value = _view;
    if (_isLocked || value == null) {
      throw StateError('a locked start result has no view');
    }
    return value;
  }
}
