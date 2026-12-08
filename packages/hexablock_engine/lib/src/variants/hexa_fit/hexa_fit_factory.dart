import '../../core/board/board.dart';
import '../../core/capabilities/capability_set.dart';
import '../../core/engine/game_engine.dart';
import '../../core/engine/game_factory.dart';
import '../../core/engine/game_rules.dart';
import '../../core/errors/invalid_value_error.dart';
import '../../core/memento/snapshot_history.dart';
import '../../core/progress/progress_model.dart';
import '../../core/time/clock.dart';
import '../../core/time/game_stopwatch.dart';
import 'fit_level.dart';
import 'fit_level_progress.dart';
import 'fit_move.dart';
import 'fit_state.dart';
import 'hexa_fit_rules.dart';

/// Creates the Hexa Fit family from one level (FR-40, FR-44, FR-45, FR-16,
/// FIT-5, FIT-6, C-21).
///
/// The level's empty figure as the board, the rules, the state with every
/// piece free, unlimited undo and redo, a stopwatch on the clock port that
/// hides the board while paused, and the progress of the level. Fit has no
/// points, so the family has no scoring policy.
class HexaFitFactory implements IGameFactory<int, FitMove, FitState> {
  /// The factory of [level]; the stopwatch reads [clock].
  HexaFitFactory(FitLevel level, IClock clock)
    : _level = level,
      _clock = clock,
      _resumed = false,
      _initialElapsedSeconds = 0,
      _initialPast = const [],
      _initialFuture = const [];

  /// A factory for resuming a saved [level] with [elapsedSeconds] already
  /// counted and [past]/[future] undo/redo stacks (FR-16, FR-45, FIT-5).
  HexaFitFactory.resumed(
    FitLevel level,
    IClock clock, {
    required int elapsedSeconds,
    List<FitSnapshot> past = const [],
    List<FitSnapshot> future = const [],
  }) : _level = level,
       _clock = clock,
       _resumed = true,
       _initialElapsedSeconds = elapsedSeconds,
       _initialPast = List.unmodifiable(past),
       _initialFuture = List.unmodifiable(future) {
    if (elapsedSeconds < 0) {
      throw InvalidValueError(
        'elapsed seconds $elapsedSeconds is below 0',
        'stopwatch-elapsed',
      );
    }
  }

  final FitLevel _level;
  final IClock _clock;
  final bool _resumed;
  final int _initialElapsedSeconds;
  final List<FitSnapshot> _initialPast;
  final List<FitSnapshot> _initialFuture;
  RedoableSnapshotHistory<FitState, FitSnapshot>? _history;
  GameStopwatch<FitState>? _stopwatch;

  /// The elapsed seconds tracked by the active stopwatch, for saving (FR-16).
  int get elapsedSeconds =>
      _stopwatch?.elapsedSeconds ?? _initialElapsedSeconds;

  /// The undo snapshots tracked by the active history, for saving (FR-16).
  List<FitSnapshot> get pastSnapshots => _history?.past ?? _initialPast;

  /// The redo snapshots tracked by the active history, for saving (FR-16).
  List<FitSnapshot> get futureSnapshots => _history?.future ?? _initialFuture;

  @override
  Board<int> createBoard() => _level.emptyBoard();

  @override
  IGameRules<int, FitMove, FitState> createRules() => const HexaFitRules();

  @override
  FitState createInitialState(Board<int> board) =>
      FitState.start(board, _level.pieceSource());

  @override
  CapabilitySet createCapabilities(GameEngine<int, FitMove, FitState> engine) {
    final history = _resumed
        ? RedoableSnapshotHistory<FitState, FitSnapshot>.restored(
            engine,
            engine.state,
            _initialPast,
            _initialFuture,
          )
        : RedoableSnapshotHistory<FitState, FitSnapshot>(engine, engine.state);
    final stopwatch = _resumed
        ? GameStopwatch<FitState>.resumed(
            _clock,
            Duration(seconds: _initialElapsedSeconds),
            started: _initialElapsedSeconds > 0 || engine.state.moves > 0,
          )
        : GameStopwatch<FitState>(_clock);
    _history = history;
    _stopwatch = stopwatch;
    engine
      ..addListener(history)
      ..addListener(stopwatch);
    return CapabilitySet(
      undoable: history,
      redoable: history,
      timer: stopwatch,
      hidesBoardWhilePaused: true,
    );
  }

  @override
  IProgressModel createProgressModel() => FitLevelProgress(_level);
}
