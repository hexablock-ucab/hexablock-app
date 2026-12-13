import 'leaderboard_entry.dart';

/// One loaded ranking page: its rows, when the server gave them (UTC) and
/// whether they are the ones remembered because it could not be asked now.
typedef LeaderboardSnapshot = ({
  List<LeaderboardEntry> entries,
  DateTime loadedAt,
  bool isStale,
});
