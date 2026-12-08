import 'package:hexablock_engine/hexablock_engine.dart';

import '../ports/input/start_game_use_case.dart';
import '../ports/output/level_repository.dart';
import '../ports/output/progress_repository.dart';
import '../ports/output/saved_game_repository.dart';
import '../ports/output/session_listener.dart';
import '../services/current_player.dart';
import '../services/session_manager.dart';
import '../session/start_result.dart';
import '../variants/variant_registry.dart';

/// Starts a new game session for any variant (FR-03, FR-19, LEVEL-1, NFR-05).
class StartGameUseCase implements IStartGameUseCase {
  /// Creates the use case.
  StartGameUseCase(
    VariantRegistry registry,
    ILevelRepository levels,
    IProgressRepository progress,
    ISavedGameRepository savedGames,
    IClock clock,
    CurrentPlayer player,
    SessionManager sessions,
  ) : _registry = registry,
      _levels = levels,
      _progress = progress,
      _savedGames = savedGames,
      _clock = clock,
      _player = player,
      _sessions = sessions;

  final VariantRegistry _registry;
  final ILevelRepository _levels;
  final IProgressRepository _progress;
  final ISavedGameRepository _savedGames;
  final IClock _clock;
  final CurrentPlayer _player;
  final SessionManager _sessions;

  @override
  Future<StartResult> execute(
    String gameId,
    String levelId,
    ISessionListener output,
  ) async {
    final module = _registry.moduleFor(gameId);
    var levelDocument = '';
    if (module.hasLevels) {
      final catalog = (await _levels.bundled(gameId))
          .mergedWith(await _levels.downloaded(gameId));
      final owner = await _player.owner();
      final records = await _progress.allOf(owner, gameId);
      final completed = {for (final record in records) record.levelId};
      if (!catalog.isUnlocked(levelId, completed)) {
        return const StartResult.locked();
      }
      levelDocument = await _levels.documentOf(catalog.headerOf(levelId));
    }

    final seed = _clock.now.microsecondsSinceEpoch & 0xFFFFFFFF;
    final session = module.startSession(levelDocument, seed);
    final view = _sessions.activate(session, output);
    await _savedGames.discard(gameId);
    await _savedGames.rememberLastPlayed((gameId: gameId, levelId: levelId));
    return StartResult.started(
      view,
      gameId: session.gameId,
      levelId: session.levelId,
    );
  }
}
