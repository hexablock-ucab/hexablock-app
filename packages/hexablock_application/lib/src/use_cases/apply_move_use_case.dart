import 'package:hexablock_engine/hexablock_engine.dart';

import '../ports/input/apply_move_use_case.dart';
import '../ports/output/level_repository.dart';
import '../ports/output/progress_repository.dart';
import '../ports/output/saved_game_repository.dart';
import '../services/current_player.dart';
import '../services/session_manager.dart';
import '../session/move_result.dart';
import '../session/player_intent.dart';

/// Submits a move to the active session and records progress on end-of-game
/// (assignment §3.4, §3.5; FR-06, FR-08, FR-16, LEVEL-1, RANK-1).
class ApplyMoveUseCase implements IApplyMoveUseCase {
  /// Creates the use case.
  ApplyMoveUseCase(
    SessionManager sessions,
    IProgressRepository progress,
    ISavedGameRepository savedGames,
    ILevelRepository levels,
    CurrentPlayer player,
    IClock clock,
  ) : _sessions = sessions,
      _progress = progress,
      _savedGames = savedGames,
      _levels = levels,
      _player = player,
      _clock = clock;

  final SessionManager _sessions;
  final IProgressRepository _progress;
  final ISavedGameRepository _savedGames;
  final ILevelRepository _levels;
  final CurrentPlayer _player;
  final IClock _clock;

  @override
  Future<MoveResult> execute(PlayerIntent intent) async {
    final session = _sessions.active;
    session.submit(intent);
    if (!session.isOver) {
      return MoveResult.ongoing();
    }

    final player = _sessions.owner;
    await _savedGames.discard(player, session.gameId);
    await _savedGames.rememberLastPlayed(player, (
      gameId: session.gameId,
      levelId: session.levelId,
    ));

    final end = session.view.phase == PhaseKind.won
        ? GameEnd.won
        : GameEnd.lost;
    var isNewBest = false;
    var stats = const <String, int>{};

    if (session.earnsResult) {
      final result = session.resultAt(_clock.now);
      stats = result.stats;
      final owner = await _player.owner();
      final hasBest = await _progress.hasBest(
        owner,
        session.gameId,
        session.levelId,
      );
      if (!hasBest ||
          session.beats(
            (await _progress.bestOf(
              owner,
              session.gameId,
              session.levelId,
            )).best,
          )) {
        await _progress.save(owner, (
          gameId: session.gameId,
          levelId: session.levelId,
          best: result,
        ));
        isNewBest = true;
      }
    }

    var nextLevelId = '';
    if (session.levelId.isNotEmpty && end == GameEnd.won) {
      final catalog = (await _levels.bundled(session.gameId))
          .mergedWith(await _levels.downloaded(session.gameId));
      if (catalog.hasNextAfter(session.levelId)) {
        nextLevelId = catalog.nextAfter(session.levelId).id;
      }
    }

    return MoveResult(end, stats, isNewBest, nextLevelId);
  }
}
