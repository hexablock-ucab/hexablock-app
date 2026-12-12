import '../../core/board/board.dart';
import '../../core/board/tile_color.dart';
import '../../core/engine/game_end.dart';
import '../../core/engine/game_engine.dart';
import '../../core/engine/game_outcome.dart';
import '../../core/engine/game_rules.dart';
import '../../core/progress/scoring_policy.dart';
import '../../core/rules/line_clear_rule.dart';
import 'lines_events.dart';
import 'lines_state.dart';

/// The generic engine bound to Hexa Lines (C-19, C-19a, C-11a).
typedef HexaLinesEngine = GameEngine<TileColor, LinesMove, LinesState>;

/// The rules of Hexa Lines (GoF Strategy: concrete strategy and context of
/// [IScoringPolicy]; FR-32, FR-33, FR-35, LINES-1, LINES-2, LINES-6, C-19c).
///
/// Orchestrates the game cycle; [LinesState] and [LineClearRule] hold the
/// domain rules.
class HexaLinesRules implements IGameRules<TileColor, LinesMove, LinesState> {
  /// Creates the rules with [scoring] and [clearRule].
  HexaLinesRules(
    IScoringPolicy<LinesState> scoring,
    LineClearRule<TileColor> clearRule,
  ) : _scoring = scoring,
      _clearRule = clearRule;

  final IScoringPolicy<LinesState> _scoring;
  final LineClearRule<TileColor> _clearRule;

  @override
  Board<TileColor> boardOf(LinesState state) => state.board;

  @override
  Validation validate(LinesState state, LinesMove move) =>
      state.canPlace(move.slot, move.at)
      ? (accepted: true, reason: '')
      : (accepted: false, reason: 'hexa-lines-does-not-fit');

  @override
  LinesState apply(LinesState state, LinesMove move) =>
      state.withPiecePlaced(move.slot, move.at);

  @override
  Resolution<LinesState> resolve(LinesState state) {
    final cleared = _clearRule.clearFullRows(state.board);
    final afterClear = state.withLinesCleared(cleared.lines, cleared.cleared);
    final scored = afterClear.withPointsAdded(_scoring.pointsFor(afterClear));
    return (
      state: scored.withTrayRefilled(),
      events: cleared.lines.isEmpty ? const [] : [LinesCleared(cleared.lines)],
    );
  }

  @override
  GameEnd evaluate(LinesState state) =>
      state.anyPieceFits ? GameEnd.ongoing : GameEnd.lost;

  @override
  GameOutcome outcomeOf(LinesState state) =>
      GameOutcome(evaluate(state), {'score': state.score});
}
