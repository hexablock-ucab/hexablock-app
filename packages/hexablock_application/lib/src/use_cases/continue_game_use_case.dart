import '../ports/input/continue_game_use_case.dart';
import '../ports/input/start_game_use_case.dart';
import '../ports/output/level_repository.dart';
import '../ports/output/saved_game_repository.dart';
import '../ports/output/session_listener.dart';
import '../services/session_manager.dart';
import '../session/start_result.dart';
import '../variants/variant_registry.dart';

/// Continues the last game played or a specific variant's saved game (FR-16,
/// FR-19).
class ContinueGameUseCase implements IContinueGameUseCase {
  /// Creates the use case.
  ContinueGameUseCase(
    ISavedGameRepository savedGames,
    VariantRegistry registry,
    ILevelRepository levels,
    SessionManager sessions,
    IStartGameUseCase startGame,
  ) : _savedGames = savedGames,
      _registry = registry,
      _levels = levels,
      _sessions = sessions,
      _startGame = startGame;

  final ISavedGameRepository _savedGames;
  final VariantRegistry _registry;
  final ILevelRepository _levels;
  final SessionManager _sessions;
  final IStartGameUseCase _startGame;

  @override
  Future<StartResult> execute(
    ISessionListener output, [
    String gameId = '',
  ]) async {
    final String targetGameId;
    final String fallbackLevelId;
    if (gameId.isNotEmpty) {
      targetGameId = gameId;
      fallbackLevelId = '';
    } else {
      if (!await _savedGames.hasLastPlayed()) {
        throw StateError('no last played game to continue');
      }
      final last = await _savedGames.lastPlayed();
      targetGameId = last.gameId;
      fallbackLevelId = last.levelId;
    }

    final module = _registry.moduleFor(targetGameId);
    if (module.savesGames && await _savedGames.hasSaved(targetGameId)) {
      final saved = await _savedGames.load(targetGameId);
      var levelDocument = '';
      if (module.hasLevels) {
        final catalog = (await _levels.bundled(targetGameId))
            .mergedWith(await _levels.downloaded(targetGameId));
        if (!catalog.contains(saved.levelId)) {
          await _savedGames.discard(targetGameId);
          if (gameId.isEmpty) {
            return _startGame.execute(targetGameId, fallbackLevelId, output);
          }
          throw StateError(
            'saved level "${saved.levelId}" of "$targetGameId" no longer exists',
          );
        }
        levelDocument = await _levels.documentOf(
          catalog.headerOf(saved.levelId),
        );
      }
      final session = module.resumeSession(saved, levelDocument);
      final view = _sessions.activate(session, output);
      await _savedGames.rememberLastPlayed((
        gameId: session.gameId,
        levelId: session.levelId,
      ));
      return StartResult.started(
        view,
        gameId: session.gameId,
        levelId: session.levelId,
      );
    }

    if (gameId.isNotEmpty) {
      throw StateError('no saved game stored for "$gameId"');
    }
    return _startGame.execute(targetGameId, fallbackLevelId, output);
  }
}
