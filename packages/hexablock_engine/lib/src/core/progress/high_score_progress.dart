import '../engine/game_outcome.dart';
import '../errors/invalid_value_error.dart';
import 'progress_model.dart';

/// Progress of the endless games (GoF Strategy: concrete strategy; FR-36,
/// FR-67, RANK-1, C-19e).
///
/// Every outcome earns a result, whose statistic is the `score`; a result is
/// better when its score is higher, and the earlier date keeps a tie.
class HighScoreProgress implements IProgressModel {
  /// Creates the model.
  const HighScoreProgress();

  static const String _score = 'score';

  @override
  bool earnsResult(GameOutcome outcome) => true;

  /// The result with the `score` of [outcome]; [at] is in UTC (check
  /// `result-utc`).
  @override
  GameResult resultOf(GameOutcome outcome, DateTime at) {
    if (!at.isUtc) {
      throw InvalidValueError(
        'the result date $at is not in UTC',
        'result-utc',
      );
    }
    return (
      stats: Map.unmodifiable({_score: outcome.stat(_score)}),
      achievedAt: at,
    );
  }

  @override
  bool isBetter(GameResult candidate, GameResult best) {
    final candidateScore = candidate.stats[_score] ?? 0;
    final bestScore = best.stats[_score] ?? 0;
    return candidateScore > bestScore ||
        (candidateScore == bestScore &&
            candidate.achievedAt.isBefore(best.achievedAt));
  }
}
