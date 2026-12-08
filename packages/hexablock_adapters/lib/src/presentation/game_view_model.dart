import 'package:hexablock_application/hexablock_application.dart';

import 'view_model.dart';

/// Drives the unified game screen for every variant through Layer 2 use cases
/// (ADR-0007, C-20, C-22, FR-03 to FR-08, FR-16, FR-19).
class GameViewModel extends ViewModel implements ISessionListener {
  /// Creates the view model over the gameplay use cases.
  GameViewModel(
    IStartGameUseCase startGame,
    IContinueGameUseCase continueGame,
    IRetryGameUseCase retryGame,
    IPlayNextLevelUseCase playNextLevel,
    ILeaveGameUseCase leaveGame,
    IApplyMoveUseCase applyMove,
    ICanApplyMoveUseCase canApplyMove,
    IUndoMoveUseCase undoMove,
    IRedoMoveUseCase redoMove,
    IPauseGameUseCase pauseGame,
    IResumeGameUseCase resumeGame,
  ) : _startGame = startGame,
      _continueGame = continueGame,
      _retryGame = retryGame,
      _playNextLevel = playNextLevel,
      _leaveGame = leaveGame,
      _applyMove = applyMove,
      _canApplyMove = canApplyMove,
      _undoMove = undoMove,
      _redoMove = redoMove,
      _pauseGame = pauseGame,
      _resumeGame = resumeGame;

  final IStartGameUseCase _startGame;
  final IContinueGameUseCase _continueGame;
  final IRetryGameUseCase _retryGame;
  final IPlayNextLevelUseCase _playNextLevel;
  final ILeaveGameUseCase _leaveGame;
  final IApplyMoveUseCase _applyMove;
  final ICanApplyMoveUseCase _canApplyMove;
  final IUndoMoveUseCase _undoMove;
  final IRedoMoveUseCase _redoMove;
  final IPauseGameUseCase _pauseGame;
  final IResumeGameUseCase _resumeGame;

  SessionView? _view;
  MoveResult? _lastResult;
  List<Effect> _lastEffects = const [];
  String _noticeKey = '';
  bool _locked = false;
  String _gameId = '';
  String _levelId = '';

  /// The current neutral view, or null before a session starts.
  SessionView? get view => _view;

  /// The end-of-game result of the finished session, or null while ongoing.
  MoveResult? get lastResult => _lastResult;

  /// Effects from the latest session update.
  List<Effect> get lastEffects => _lastEffects;

  /// Translation key for the current notice (rejection or milestone), or empty.
  String get noticeKey => _noticeKey;

  /// Whether the last start attempt targeted a locked level.
  bool get isLocked => _locked;

  /// The id of the active game.
  String get gameId => _gameId;

  /// The id of the active level, or empty for endless games.
  String get levelId => _levelId;

  /// Starts [gameId] at [levelId] (empty for endless games).
  Future<bool> start(String gameId, String levelId) async {
    final result = await _startGame.execute(gameId, levelId, this);
    if (result.isLocked) {
      _locked = true;
      notifyListeners();
      return false;
    }
    _gameId = gameId;
    _levelId = levelId;
    _resetWith(result.view);
    return true;
  }

  /// Continues the last played game (or resumes its saved state).
  Future<bool> continueGame(String gameId, String levelId) async {
    final result = await _continueGame.execute(this);
    if (result.isLocked) {
      _locked = true;
      notifyListeners();
      return false;
    }
    _gameId = gameId;
    _levelId = levelId;
    _resetWith(result.view);
    return true;
  }

  /// Whether dropping tray piece [slot] onto [cell] fits completely in the
  /// active game right now, answered by the engine through the presenter
  /// (FR-32, FR-41, FIT-8, C-20).
  bool pieceFitsAt(int slot, List<int> cell) =>
      _view != null && _canApplyMove.execute(PlayerIntent.drop(slot, cell));

  /// Whether the active game allows lifting a placed piece from [cell]
  /// (FR-41, FIT-8, C-20).
  bool canLiftPieceAt(List<int> cell) =>
      _view != null && _canApplyMove.execute(PlayerIntent.lift(cell));

  /// Submits [intent] to the active session.
  Future<void> apply(PlayerIntent intent) async {
    if (_view == null) {
      return;
    }
    _noticeKey = '';
    final result = await _applyMove.execute(intent);
    if (result.isOver) {
      _lastResult = result;
      notifyListeners();
    }
  }

  /// Undoes the last move when supported and allowed.
  void undo() {
    _noticeKey = '';
    _undoMove.execute();
  }

  /// Redoes the last undone move when supported and allowed.
  void redo() {
    _noticeKey = '';
    _redoMove.execute();
  }

  /// Pauses the active game and saves it when saveable.
  Future<void> pause() => _pauseGame.execute();

  /// Resumes the paused game.
  void resume() => _resumeGame.execute();

  /// Restarts the active game or level from scratch.
  Future<void> retry() async {
    final result = await _retryGame.execute(this);
    if (!result.isLocked) {
      _resetWith(result.view);
    }
  }

  /// Starts the level following the completed one.
  Future<bool> playNextLevel() async {
    final nextId = _lastResult?.nextLevelId ?? '';
    final result = await _playNextLevel.execute(this);
    if (result.isLocked) {
      return false;
    }
    if (nextId.isNotEmpty) {
      _levelId = nextId;
    }
    _resetWith(result.view);
    return true;
  }

  /// Leaves the active game, saving if in progress and saveable.
  Future<void> leave() async {
    await _leaveGame.execute();
    _view = null;
    _lastResult = null;
    _lastEffects = const [];
    _noticeKey = '';
    _locked = false;
    notifyListeners();
  }

  /// Clears any displayed notice.
  void clearNotice() {
    if (_noticeKey.isNotEmpty) {
      _noticeKey = '';
      notifyListeners();
    }
  }

  @override
  void onSessionUpdated(SessionUpdate update) {
    _view = update.view;
    _lastEffects = update.effects;
    if (update.rejection.isNotEmpty) {
      _noticeKey = update.rejection;
    } else if (update.effects.any((e) => e.kind == 'target-reached')) {
      _noticeKey = 'mergeReachedTitle';
    }
    notifyListeners();
  }

  void _resetWith(SessionView initial) {
    _view = initial;
    _lastResult = null;
    _lastEffects = const [];
    _noticeKey = '';
    _locked = false;
    notifyListeners();
  }
}
