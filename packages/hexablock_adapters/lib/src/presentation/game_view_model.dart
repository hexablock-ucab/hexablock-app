import 'dart:async';
import 'dart:math' as math;

import 'package:hexablock_application/hexablock_application.dart';

import 'view_model.dart';

/// Drives the unified game screen for every variant through Layer 2 use cases
/// (ADR-0007, ADR-0009, C-20, C-22, FR-03 to FR-08, FR-15, FR-16, FR-19).
class GameViewModel extends ViewModel implements ISessionListener {
  /// Creates the view model over the gameplay use cases and optional
  /// background [sync] triggered on game completion (ADR-0009 §1).
  GameViewModel(
    IStartGameUseCase startGame,
    IContinueGameUseCase continueGame,
    IRetryGameUseCase retryGame,
    IPlayNextLevelUseCase playNextLevel,
    ILeaveGameUseCase leaveGame,
    IApplyMoveUseCase applyMove,
    ICanApplyMoveUseCase canApplyMove,
    IPreviewRowsUseCase previewRows,
    IUndoMoveUseCase undoMove,
    IRedoMoveUseCase redoMove,
    IPauseGameUseCase pauseGame,
    IResumeGameUseCase resumeGame, {
    this._sync,
  }) : _startGame = startGame,
       _continueGame = continueGame,
       _retryGame = retryGame,
       _playNextLevel = playNextLevel,
       _leaveGame = leaveGame,
       _applyMove = applyMove,
       _canApplyMove = canApplyMove,
       _previewRows = previewRows,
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
  final IPreviewRowsUseCase _previewRows;
  final IUndoMoveUseCase _undoMove;
  final IRedoMoveUseCase _redoMove;
  final IPauseGameUseCase _pauseGame;
  final IResumeGameUseCase _resumeGame;
  final ISyncWithServerUseCase? _sync;

  SessionView? _view;
  MoveResult? _lastResult;
  List<Effect> _lastEffects = const [];
  String _noticeKey = '';
  Map<String, Object> _noticeArgs = const {};
  bool _locked = false;
  String _gameId = '';
  String _levelId = '';
  int _bestReached = 0;

  /// The current neutral view, or null before a session starts.
  SessionView? get view => _view;

  /// The end-of-game result of the finished session, or null while ongoing.
  MoveResult? get lastResult => _lastResult;

  /// The best score of the games that ended since the player opened this one,
  /// the discarded ones included; 0 when none did. The game in play does not
  /// count yet.
  int get bestReached => _bestReached;

  /// Effects from the latest session update.
  List<Effect> get lastEffects => _lastEffects;

  /// Translation key for the current notice (a rejection or the notice of
  /// the variant), or empty.
  String get noticeKey => _noticeKey;

  /// The values of the placeholders of [noticeKey].
  Map<String, Object> get noticeArgs => _noticeArgs;

  /// Whether the last start attempt targeted a locked level.
  bool get isLocked => _locked;

  /// The id of the active game.
  String get gameId => _gameId;

  /// The id of the active level, or empty for endless games.
  String get levelId => _levelId;

  /// Starts [gameId] at [levelId] (empty for endless games).
  Future<bool> start(String gameId, String levelId) async {
    _bestReached = 0;
    return _open(await _startGame.execute(gameId, levelId, this));
  }

  /// Continues [gameId]: resumes its saved game or restarts its last level
  /// played; the game and level shown are the ones the use case started.
  Future<bool> continueGame(String gameId) async {
    _bestReached = 0;
    return _open(await _continueGame.execute(gameId, this));
  }

  /// Submits [intent] to the active session.
  Future<void> apply(PlayerIntent intent) async {
    if (_view == null) {
      return;
    }
    _noticeKey = '';
    final result = await _applyMove.execute(intent);
    if (result.isOver) {
      _lastResult = result;
      _reached(result.stats);
      notifyListeners();
      _send();
    }
  }

  /// Whether dropping tray or board piece [slot] onto [cell] would be accepted
  /// by the active session without modifying it (FR-32, FR-41, FIT-8).
  bool pieceFitsAt(int slot, List<int> cell) =>
      _view != null &&
      slot >= 0 &&
      _canApplyMove.execute(PlayerIntent.drop(slot, cell));

  /// The rows a piece held over [cells] would clear (spec §7.1).
  List<List<List<int>>> rowsFilledBy(List<List<int>> cells) =>
      _previewRows.execute(cells);

  /// Whether a placed piece can be lifted from [cell] in the active session
  /// without modifying it (FR-42, FIT-8).
  bool canLiftPieceAt(List<int> cell) =>
      _view != null && _canApplyMove.execute(PlayerIntent.lift(cell));

  /// Whether a swipe in [direction] would change the board of the active
  /// session, without modifying it (FR-61, FR-70).
  bool swipeMoves(int direction) =>
      _view != null && _canApplyMove.execute(PlayerIntent.swipe(direction));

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
    _open(await _retryGame.execute(this));
  }

  /// Starts the level following the completed one.
  Future<bool> playNextLevel() async =>
      _open(await _playNextLevel.execute(this));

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
      _showNotice(update.rejection, const {});
    } else if (update.notice.key.isNotEmpty) {
      _showNotice(update.notice.key, update.notice.args);
    }
    notifyListeners();
  }

  void _showNotice(String key, Map<String, Object> args) {
    _noticeKey = key;
    _noticeArgs = args;
  }

  bool _open(StartResult result) {
    if (result.isLocked) {
      _locked = true;
      notifyListeners();
      return false;
    }
    _gameId = result.gameId;
    _levelId = result.levelId;
    _reached(result.newBest);
    _resetWith(result.view);
    if (result.newBest.isNotEmpty) {
      _send();
    }
    return true;
  }

  void _reached(Map<String, int> stats) =>
      _bestReached = math.max(_bestReached, stats.score);

  void _send() {
    if (_sync != null) {
      unawaited(_sync.execute());
    }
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
