import 'session_view.dart';

/// The answer of a use case that opens a game (start, continue, retry, next
/// level): whether the level is locked (LEVEL-1) and, when open, its first
/// view.
class StartResult {
  /// A started game with its first [view] and active [gameId]/[levelId].
  const StartResult.started(
    SessionView view, {
    String gameId = '',
    String levelId = '',
  }) : _isLocked = false,
       _view = view,
       _gameId = gameId,
       _levelId = levelId;

  /// A locked level: no session was started.
  const StartResult.locked()
    : _isLocked = true,
      _view = null,
      _gameId = '',
      _levelId = '';

  final bool _isLocked;
  final SessionView? _view;
  final String _gameId;
  final String _levelId;

  /// Whether the requested level is locked.
  bool get isLocked => _isLocked;

  /// The id of the started game; empty when [isLocked] is true.
  String get gameId => _gameId;

  /// The id of the started level, or empty for endless games or locked results.
  String get levelId => _levelId;

  /// The first view of the started game; only when [isLocked] is false.
  SessionView get view {
    final value = _view;
    if (_isLocked || value == null) {
      throw StateError('a locked start result has no view');
    }
    return value;
  }
}
