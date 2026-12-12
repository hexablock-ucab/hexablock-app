import '../../core/board/board.dart';
import '../../core/engine/game_end.dart';
import '../../core/engine/game_engine.dart';
import '../../core/engine/game_outcome.dart';
import '../../core/engine/game_rules.dart';
import '../../core/progress/scoring_policy.dart';
import 'cascade_transfer_rule.dart';
import 'color_stack.dart';
import 'sort_level.dart';
import 'sort_state.dart';

/// The generic engine bound to Hexa Sort (C-19a).
typedef HexaSortEngine = GameEngine<ColorStack, SortMove, SortState>;

/// The rules of Hexa Sort (FR-51 to FR-54, SORT-5, SORT-6, C-19c).
///
/// They orchestrate; the level, the state and the cascade hold the logic.
class HexaSortRules implements IGameRules<ColorStack, SortMove, SortState> {
  /// The rules of [level], with [cascade] and [scoring].
  HexaSortRules(
    SortLevel level,
    CascadeTransferRule cascade,
    IScoringPolicy<SortState> scoring,
  ) : _level = level,
      _cascade = cascade,
      _scoring = scoring;

  final SortLevel _level;
  final CascadeTransferRule _cascade;
  final IScoringPolicy<SortState> _scoring;

  @override
  Board<ColorStack> boardOf(SortState state) => state.board;

  @override
  Validation validate(SortState state, SortMove move) {
    if (!state.hasStackAt(move.slot)) {
      return (accepted: false, reason: 'hexa-sort-slot-empty');
    }
    return state.canPlaceAt(move.at)
        ? (accepted: true, reason: '')
        : (accepted: false, reason: 'hexa-sort-cell-taken');
  }

  @override
  SortState apply(SortState state, SortMove move) =>
      state.withStackPlaced(move.slot, move.at);

  @override
  Resolution<SortState> resolve(SortState state) {
    final cascade = _cascade.resolveFrom(state.board, state.lastPlaced);
    final after = state.withCascade(cascade.board, cascade.removed);
    return (
      state: after
          .withPointsAdded(_scoring.pointsFor(after))
          .withTrayRefilled(),
      events: cascade.events,
    );
  }

  @override
  GameEnd evaluate(SortState state) {
    if (_level.isGoalMet(state.goals)) {
      return GameEnd.won;
    }
    return state.hasEmptyCell ? GameEnd.ongoing : GameEnd.lost;
  }

  @override
  GameOutcome outcomeOf(SortState state) => GameOutcome(evaluate(state), {
    'score': state.score,
    'moves': state.moves,
  });
}
