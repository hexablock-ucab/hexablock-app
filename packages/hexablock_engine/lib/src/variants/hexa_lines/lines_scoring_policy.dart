import '../../core/progress/scoring_policy.dart';
import 'lines_state.dart';

/// Points of one Hexa Lines move (GoF Strategy: concrete strategy; FR-34,
/// FR-05, LINES-3): `cellsPlaced + 10 * L * L * streak`.
class LinesScoringPolicy implements IScoringPolicy<LinesState> {
  /// Creates the policy.
  const LinesScoringPolicy();

  static const int _lineBonus = 10;

  @override
  int pointsFor(LinesState after) {
    final lines = after.linesClearedLastMove;
    return after.cellsPlacedLastMove +
        _lineBonus * lines * lines * after.streak;
  }
}
