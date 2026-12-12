import 'package:hexablock_engine/hexablock_engine.dart';

import '../ports/input/get_leaderboard_use_case.dart';
import '../ports/output/leaderboard_gateway.dart';
import '../services/current_player.dart';
import '../session/leaderboard_entry.dart';

/// Fetches one page of a global or per-level leaderboard and marks the
/// signed-in player's row (`isMine`; FR-13, FR-22, RANK-1..3, C-22).
class GetLeaderboardUseCase implements IGetLeaderboardUseCase {
  /// Creates the use case; [pageSize] must be between 1 and 100 (the API
  /// contract limit).
  GetLeaderboardUseCase(
    ILeaderboardGateway gateway,
    CurrentPlayer player,
    int pageSize,
  ) : _gateway = gateway,
      _player = player,
      _pageSize = pageSize {
    if (pageSize < 1 || pageSize > 100) {
      throw InvalidValueError(
        'leaderboard pageSize must be between 1 and 100, got $pageSize',
        'leaderboard-page-size',
      );
    }
  }

  final ILeaderboardGateway _gateway;
  final CurrentPlayer _player;
  final int _pageSize;

  @override
  Future<List<LeaderboardEntry>> execute(
    String gameId,
    String levelId,
    int page,
  ) async {
    if (page < 0) {
      throw InvalidValueError(
        'leaderboard page must be non-negative, got $page',
        'leaderboard-page',
      );
    }
    final entries = await _gateway.fetch(
      gameId,
      levelId,
      _pageSize,
      page * _pageSize,
    );
    final signedInUserId = await _player.isSignedIn()
        ? (await _player.session()).userId
        : '';
    return List.unmodifiable([
      for (final entry in entries)
        entry.markedMine(
          signedInUserId.isNotEmpty && entry.userId == signedInUserId,
        ),
    ]);
  }
}
