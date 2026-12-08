import '../../core/progress/scoring_policy.dart';
import 'sort_state.dart';

/// Hexa Sort scoring (SCORE-1): 10 points per tile removed in the move.
class SortScoringPolicy implements IScoringPolicy<SortState> {
  /// The policy; it holds no state.
  const SortScoringPolicy();

  static const int _pointsPerTile = 10;

  @override
  int pointsFor(SortState after) => after.tilesRemovedLastMove * _pointsPerTile;
}
