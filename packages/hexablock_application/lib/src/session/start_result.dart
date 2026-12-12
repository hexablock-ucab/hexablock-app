import 'session_view.dart';

/// The answer of a use case that opens a game (start, continue, retry, next
/// level): whether the level is locked (LEVEL-1) and, when open, the game
/// and level that actually started and its first view (FR-19).
class StartResult {
  /// A started game of [gameId] at [levelId] (empty for an endless game)
  /// with its first [view]; [newBest] has the statistics of the game it
  /// replaced when they are a new best.
  const StartResult.started(
    String gameId,
    String levelId,
    SessionView view, {
    this._newBest = const {},
  }) : _isLocked = false,
       _gameId = gameId,
       _levelId = levelId,
       _view = view;

  /// A locked level: no session was started.
  const StartResult.locked()
    : _isLocked = true,
      _gameId = '',
      _levelId = '',
      _view = null,
      _newBest = const {};

  final bool _isLocked;
  final String _gameId;
  final String _levelId;
  final SessionView? _view;
  final Map<String, int> _newBest;

  /// Whether the requested level is locked.
  bool get isLocked => _isLocked;

  /// The game that started; only when [isLocked] is false.
  String get gameId => _started(_gameId);

  /// The level that started, or empty for an endless game; only when
  /// [isLocked] is false.
  String get levelId => _started(_levelId);

  /// The statistics of the discarded game that are a new best of the player;
  /// empty when no saved game was replaced or it did not beat the best one
  /// (RANK-4).
  Map<String, int> get newBest => _newBest;

  /// The first view of the started game; only when [isLocked] is false.
  SessionView get view {
    final value = _view;
    if (_isLocked || value == null) {
      throw StateError('a locked start result has no view');
    }
    return value;
  }

  T _started<T>(T value) {
    if (_isLocked) {
      throw StateError('a locked start result started no game');
    }
    return value;
  }
}
