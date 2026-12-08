import 'package:hexablock_engine/hexablock_engine.dart';

/// One row of a global or per-level leaderboard (FR-13, FR-22, RANK-1..3).
///
/// Unused metrics for a given board mode are `0`.
class LeaderboardEntry {
  /// Creates a checked leaderboard row; [rank] must be at least 1 and
  /// [achievedAt] must be in UTC.
  LeaderboardEntry(
    int rank,
    String userId,
    String username,
    int score,
    int stars,
    int levelsCompleted,
    int moves,
    int seconds,
    DateTime achievedAt,
    bool isMine,
  ) : _rank = rank,
      _userId = userId,
      _username = username,
      _score = score,
      _stars = stars,
      _levelsCompleted = levelsCompleted,
      _moves = moves,
      _seconds = seconds,
      _achievedAt = achievedAt,
      _isMine = isMine {
    if (rank < 1) {
      throw InvalidValueError(
        'leaderboard rank must be at least 1, got $rank',
        'leaderboard-rank',
      );
    }
    if (!achievedAt.isUtc) {
      throw InvalidValueError(
        'leaderboard achievedAt $achievedAt must be in UTC',
        'result-utc',
      );
    }
  }

  final int _rank;
  final String _userId;
  final String _username;
  final int _score;
  final int _stars;
  final int _levelsCompleted;
  final int _moves;
  final int _seconds;
  final DateTime _achievedAt;
  final bool _isMine;

  /// 1-based position on the leaderboard.
  int get rank => _rank;

  /// Stable user UUID.
  String get userId => _userId;

  /// Public display name.
  String get username => _username;

  /// Score (endless variants or informative Sort score).
  int get score => _score;

  /// Stars earned (single level or sum across completed levels).
  int get stars => _stars;

  /// Number of completed levels on a global level-based leaderboard.
  int get levelsCompleted => _levelsCompleted;

  /// Move count (single level or sum across completed levels).
  int get moves => _moves;

  /// Elapsed seconds (Hexa Fit only).
  int get seconds => _seconds;

  /// UTC timestamp when the result was achieved.
  DateTime get achievedAt => _achievedAt;

  /// Whether this row belongs to the currently signed-in player.
  bool get isMine => _isMine;

  /// Returns a copy marked with [mine].
  LeaderboardEntry markedMine(bool mine) => LeaderboardEntry(
    _rank,
    _userId,
    _username,
    _score,
    _stars,
    _levelsCompleted,
    _moves,
    _seconds,
    _achievedAt,
    mine,
  );
}
