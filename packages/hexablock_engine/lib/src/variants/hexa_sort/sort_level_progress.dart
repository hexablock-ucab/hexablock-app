import '../../core/engine/game_end.dart';
import '../../core/engine/game_outcome.dart';
import '../../core/errors/invalid_value_error.dart';
import '../../core/progress/progress_model.dart';
import 'sort_level.dart';

/// Hexa Sort progress for one level (SORT-7, RANK-1, C-19e).
///
/// Only a won level earns a result, with its stars, moves and the informative
/// score. Better by stars, then fewer moves, then the earlier date.
class SortLevelProgress implements IProgressModel {
  /// The progress of [level].
  SortLevelProgress(SortLevel level) : _level = level;

  final SortLevel _level;

  static const String _stars = 'stars';
  static const String _moves = 'moves';
  static const String _score = 'score';

  @override
  bool earnsResult(GameOutcome outcome) => outcome.end == GameEnd.won;

  @override
  GameResult resultOf(GameOutcome outcome, DateTime at) {
    if (!at.isUtc) {
      throw InvalidValueError(
        'the result date $at is not in UTC',
        'result-utc',
      );
    }
    final moves = outcome.stat(_moves);
    return (
      stats: Map.unmodifiable({
        _stars: _level.starsFor(moves),
        _moves: moves,
        _score: outcome.stat(_score),
      }),
      achievedAt: at,
    );
  }

  @override
  bool isBetter(GameResult candidate, GameResult best) =>
      outranks(candidate, best);

  /// Whether [candidate] is better than [best] in the Hexa Sort order
  /// (RANK-1); it needs no level, so the variant module and the sync use it
  /// too.
  static bool outranks(GameResult candidate, GameResult best) {
    final stars = (candidate.stats[_stars] ?? 0) - (best.stats[_stars] ?? 0);
    if (stars != 0) {
      return stars > 0;
    }
    final moves = (candidate.stats[_moves] ?? 0) - (best.stats[_moves] ?? 0);
    if (moves != 0) {
      return moves < 0;
    }
    return candidate.achievedAt.isBefore(best.achievedAt);
  }
}
