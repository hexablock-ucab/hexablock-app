import '../../core/board/board.dart';
import '../../core/capabilities/capability_set.dart';
import '../../core/engine/game_engine.dart';
import '../../core/engine/game_factory.dart';
import '../../core/engine/game_rules.dart';
import '../../core/memento/snapshot_history.dart';
import '../../core/progress/progress_model.dart';
import '../../core/time/clock.dart';
import '../../core/time/game_stopwatch.dart';
import 'fit_level.dart';
import 'fit_level_progress.dart';
import 'fit_move.dart';
import 'fit_state.dart';
import 'hexa_fit_rules.dart';

/// Creates the Hexa Fit family from one level (FR-40, FR-44, FR-45, FIT-5,
/// FIT-6, C-21).
///
/// The level's empty figure as the board, the rules, the state with every
/// piece free, unlimited undo and redo, a stopwatch on the clock port that
/// hides the board while paused, and the progress of the level. Fit has no
/// points, so the family has no scoring policy.
class HexaFitFactory implements IGameFactory<int, FitMove, FitState> {
  /// The factory of [level]; the stopwatch reads [clock].
  HexaFitFactory(FitLevel level, IClock clock) : _level = level, _clock = clock;

  final FitLevel _level;
  final IClock _clock;

  @override
  Board<int> createBoard() => _level.emptyBoard();

  @override
  IGameRules<int, FitMove, FitState> createRules() => const HexaFitRules();

  @override
  FitState createInitialState(Board<int> board) =>
      FitState.start(board, _level.pieceSource());

  @override
  CapabilitySet createCapabilities(GameEngine<int, FitMove, FitState> engine) {
    final history = RedoableSnapshotHistory<FitState, FitSnapshot>(
      engine,
      engine.state,
    );
    final stopwatch = GameStopwatch<FitState>(_clock);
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
