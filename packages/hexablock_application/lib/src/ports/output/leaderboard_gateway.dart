import '../../session/leaderboard_entry.dart';

/// Output port for public leaderboards (`GET /leaderboards/{gameId}` and
/// `GET /leaderboards/{gameId}/levels/{levelId}`; FR-13, FR-22, NFR-02).
abstract interface class ILeaderboardGateway {
  /// Fetches one page of the global leaderboard for [gameId] (when [levelId]
  /// is empty) or the per-level leaderboard for [levelId].
  Future<List<LeaderboardEntry>> fetch(
    String gameId,
    String levelId,
    int limit,
    int offset,
  );
}
