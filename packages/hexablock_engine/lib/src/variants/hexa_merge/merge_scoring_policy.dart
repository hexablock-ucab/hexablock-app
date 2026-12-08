import '../../core/progress/scoring_policy.dart';
import 'merge_state.dart';

/// Points of one Hexa Merge swipe (GoF Strategy: concrete strategy; FR-65,
/// SCORE-2): the sum of the values produced by every merge in that move.
class MergeScoringPolicy implements IScoringPolicy<MergeState> {
  /// Creates the policy.
  const MergeScoringPolicy();

  @override
  int pointsFor(MergeState after) {
    var total = 0;
    for (final tile in after.mergedLastMove.values) {
      total += tile.value;
    }
    return total;
  }
}
