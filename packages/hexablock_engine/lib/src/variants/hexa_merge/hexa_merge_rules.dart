import '../../core/board/board.dart';
import '../../core/engine/game_end.dart';
import '../../core/engine/game_engine.dart';
import '../../core/engine/game_outcome.dart';
import '../../core/engine/game_rules.dart';
import '../../core/events/game_event.dart';
import '../../core/progress/scoring_policy.dart';
import '../../core/rules/slide_merge_rule.dart';
import 'merge_events.dart';
import 'merge_state.dart';
import 'number_tile.dart';

/// The generic engine bound to Hexa Merge (C-19, C-19a, C-11a).
typedef HexaMergeEngine = GameEngine<NumberTile, MergeMove, MergeState>;

/// The rules of Hexa Merge (GoF Strategy: concrete strategy and context of
/// [IScoringPolicy]; FR-61 to FR-65, FR-67, MERGE-1 to MERGE-3, C-19c).
///
/// Orchestrates the game cycle; [MergeState] and [SlideMergeRule] hold the
/// domain rules.
class HexaMergeRules implements IGameRules<NumberTile, MergeMove, MergeState> {
  /// Creates the rules with [scoring] and [slideRule].
  HexaMergeRules(
    IScoringPolicy<MergeState> scoring,
    ISlideMergeRule<NumberTile> slideRule,
  ) : _scoring = scoring,
      _slideRule = slideRule;

  final IScoringPolicy<MergeState> _scoring;
  final ISlideMergeRule<NumberTile> _slideRule;

  @override
  Board<NumberTile> boardOf(MergeState state) => state.board;

  @override
  Validation validate(MergeState state, MergeMove move) {
    final direction = move.direction;
    if (direction < 0 ||
        direction >= state.board.directionCount ||
        !_slideRule.changes(state.board, direction)) {
      return (accepted: false, reason: 'hexa-merge-nothing-moves');
    }
    return (accepted: true, reason: '');
  }

  @override
  MergeState apply(MergeState state, MergeMove move) {
    final slid = _slideRule.slide(state.board, move.direction);
    return state.withSlideApplied(slid.board, slid.merged, slid.moves);
  }

  @override
  Resolution<MergeState> resolve(MergeState state) {
    final scored = state.withPointsAdded(_scoring.pointsFor(state));
    final reachedCells = scored.targetReachedCellsLastMove;
    final newlyReached = !scored.targetReached && reachedCells.isNotEmpty;
    final tracked = newlyReached ? scored.withTargetReached() : scored;
    final spawned = tracked.withTileSpawned();
    return (
      state: spawned.state,
      events: <GameEvent>[
        if (state.slidLastMove.isNotEmpty) TilesSlid(state.slidLastMove),
        if (state.mergedLastMove.isNotEmpty)
          TilesMerged(state.mergedLastMove.keys),
        if (newlyReached) TargetReached(reachedCells),
        TileSpawned(spawned.at),
      ],
    );
  }

  @override
  GameEnd evaluate(MergeState state) =>
      _slideRule.canSlide(state.board) ? GameEnd.ongoing : GameEnd.lost;

  @override
  GameOutcome outcomeOf(MergeState state) =>
      GameOutcome(evaluate(state), {'score': state.score});
}
