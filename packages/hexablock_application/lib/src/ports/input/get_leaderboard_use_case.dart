import '../../session/leaderboard_snapshot.dart';

/// Input port: loads one page of a global or per-level leaderboard and marks
/// the signed-in player's row (FR-13, FR-22, RANK-1..3, C-22).
abstract interface class IGetLeaderboardUseCase {
  /// Loads page [page] (0-based) for [gameId] (and [levelId] when non-empty).
  /// When the server cannot answer, the page remembered is given as stale.
  Future<LeaderboardSnapshot> execute(String gameId, String levelId, int page);
}
