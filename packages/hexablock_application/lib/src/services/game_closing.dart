import 'package:hexablock_engine/hexablock_engine.dart';

import '../ports/output/saved_game_repository.dart';
import '../session/move_result.dart';
import '../variants/playable_session.dart';
import 'best_results.dart';
import 'current_player.dart';
import 'level_catalogs.dart';
import 'session_manager.dart';

/// What happens when a game ends: its saved state goes, it becomes the last
/// one played, its result is kept if it is the best and the next level is
/// found (FR-06, FR-08, FR-16, LEVEL-1, RANK-1).
class GameClosing {
  /// Creates the service.
  GameClosing(
    SessionManager sessions,
    BestResults results,
    ISavedGameRepository savedGames,
    LevelCatalogs catalogs,
    CurrentPlayer player,
    IClock clock,
  ) : _sessions = sessions,
      _results = results,
      _savedGames = savedGames,
      _catalogs = catalogs,
      _player = player,
      _clock = clock;

  final SessionManager _sessions;
  final BestResults _results;
  final ISavedGameRepository _savedGames;
  final LevelCatalogs _catalogs;
  final CurrentPlayer _player;
  final IClock _clock;

  /// Closes [session], which is over, and says how it ended.
  Future<MoveResult> close(IPlayableSession session) async {
    final player = _sessions.owner;
    await _savedGames.discard(player, session.gameId);
    await _savedGames.rememberLastPlayed(player, (
      gameId: session.gameId,
      levelId: session.levelId,
    ));

    final end = session.end;
    var isNewBest = false;
    var stats = const <String, int>{};

    if (session.earnsResult) {
      final result = session.resultAt(_clock.now);
      stats = result.stats;
      isNewBest = await _results.keepIfBest(
        await _player.owner(),
        session,
        result,
      );
    }

    var nextLevelId = '';
    if (session.levelId.isNotEmpty && end == GameEnd.won) {
      final catalog = await _catalogs.of(session.gameId);
      if (catalog.hasNextAfter(session.levelId)) {
        nextLevelId = catalog.nextAfter(session.levelId).id;
      }
    }

    return MoveResult(end, stats, isNewBest, nextLevelId);
  }
}
