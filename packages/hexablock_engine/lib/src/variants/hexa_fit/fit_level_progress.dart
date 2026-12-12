import '../../core/engine/game_end.dart';
import '../../core/engine/game_outcome.dart';
import '../../core/errors/invalid_value_error.dart';
import '../../core/progress/progress_model.dart';
import 'fit_level.dart';

/// Hexa Fit progress for one level (FIT-3, FR-44, RANK-1, C-19e).
///
/// A covered figure earns a result, with the stars of the level, the moves
/// and the seconds. Better by stars, then fewer moves, then fewer seconds,
/// then the earlier date.
class FitLevelProgress implements IProgressModel {
  /// The progress of [level].
  FitLevelProgress(FitLevel level) : _level = level;

  final FitLevel _level;

  static const String _stars = 'stars';
  static const String _moves = 'moves';
  static const String _seconds = 'seconds';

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
    final seconds = outcome.stat(_seconds);
    return (
      stats: Map.unmodifiable({
        _stars: _level.starsFor(moves, seconds),
        _moves: moves,
        _seconds: seconds,
      }),
      achievedAt: at,
    );
  }

  @override
  bool isBetter(GameResult candidate, GameResult best) =>
      outranks(candidate, best);

  /// Whether [candidate] is better than [best] in the Hexa Fit order
  /// (RANK-1); it needs no level, so the variant module and the sync use it
  /// too.
  static bool outranks(GameResult candidate, GameResult best) {
    final stars = (candidate.stats[_stars] ?? 0) - (best.stats[_stars] ?? 0);
    if (stars != 0) {
      return stars > 0;
    }
    for (final key in const [_moves, _seconds]) {
      final difference = (candidate.stats[key] ?? 0) - (best.stats[key] ?? 0);
      if (difference != 0) {
        return difference < 0;
      }
    }
    return candidate.achievedAt.isBefore(best.achievedAt);
  }
}
