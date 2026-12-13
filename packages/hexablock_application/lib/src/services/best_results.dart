import 'package:hexablock_engine/hexablock_engine.dart';

import '../ports/output/progress_repository.dart';
import '../session/progress_owner.dart';
import '../variants/playable_session.dart';

/// The best results of the players (RANK-1, RANK-2): what a game that is over
/// leaves, whether it was won, lost or discarded (RANK-4).
class BestResults {
  /// The results stored in [progress].
  BestResults(IProgressRepository progress) : _progress = progress;

  final IProgressRepository _progress;

  /// Keeps [result] of [session] for [owner] when it beats the stored one, or
  /// when there is none; answers whether it was kept. A kept result waits to
  /// be sent (ADR-0009).
  Future<bool> keepIfBest(
    ProgressOwner owner,
    IPlayableSession session,
    GameResult result,
  ) async {
    final gameId = session.gameId;
    final levelId = session.levelId;
    if (await _progress.hasBest(owner, gameId, levelId) &&
        !session.beats((await _progress.bestOf(owner, gameId, levelId)).best)) {
      return false;
    }
    await _progress.save(owner, (
      gameId: gameId,
      levelId: levelId,
      best: result,
    ));
    return true;
  }
}
