import '../../core/board/board.dart';
import '../../core/engine/game_end.dart';
import '../../core/engine/game_engine.dart';
import '../../core/engine/game_outcome.dart';
import '../../core/engine/game_rules.dart';
import 'fit_move.dart';
import 'fit_state.dart';

/// The generic engine bound to Hexa Fit (C-19a).
typedef HexaFitEngine = GameEngine<int, FitMove, FitState>;

/// The rules of Hexa Fit (FR-41 to FR-43, FIT-2, FIT-4, FIT-7, C-19c).
///
/// They orchestrate; the moves and the state hold the logic. Nothing settles
/// after a move, a covered figure wins and a Fit level is never lost.
class HexaFitRules implements IGameRules<int, FitMove, FitState> {
  /// The rules; they hold no state.
  const HexaFitRules();

  @override
  Board<int> boardOf(FitState state) => state.board;

  @override
  Validation validate(FitState state, FitMove move) => move.validate(state);

  @override
  FitState apply(FitState state, FitMove move) => move.applyTo(state);

  @override
  Resolution<FitState> resolve(FitState state) =>
      (state: state, events: const []);

  @override
  GameEnd evaluate(FitState state) =>
      state.isCovered ? GameEnd.won : GameEnd.ongoing;

  @override
  GameOutcome outcomeOf(FitState state) =>
      GameOutcome(evaluate(state), {'moves': state.moves});
}
