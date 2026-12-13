import '../session/leaderboard_snapshot.dart';
import '../session/progress_owner.dart';

/// The last ranking page loaded of each game, level and page, while the app is
/// open. It is kept for each player apart, so nobody is shown the rows that
/// were marked as another account's (FR-13).
class LeaderboardMemory {
  final Map<(ProgressOwner, String, String, int), LeaderboardSnapshot> _pages =
      {};

  /// Keeps [snapshot] as the last one [owner] loaded of that page.
  void keep(
    ProgressOwner owner,
    String gameId,
    String levelId,
    int page,
    LeaderboardSnapshot snapshot,
  ) => _pages[(owner, gameId, levelId, page)] = snapshot;

  /// Whether [owner] loaded that page before.
  bool has(ProgressOwner owner, String gameId, String levelId, int page) =>
      _pages.containsKey((owner, gameId, levelId, page));

  /// The page [owner] loaded, marked as stale; only when [has] it.
  LeaderboardSnapshot recall(
    ProgressOwner owner,
    String gameId,
    String levelId,
    int page,
  ) {
    final kept = _pages[(owner, gameId, levelId, page)]!;
    return (entries: kept.entries, loadedAt: kept.loadedAt, isStale: true);
  }
}
