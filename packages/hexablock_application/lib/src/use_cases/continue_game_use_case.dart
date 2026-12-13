import 'package:hexablock_engine/hexablock_engine.dart';

import '../ports/input/continue_game_use_case.dart';
import '../ports/input/start_game_use_case.dart';
import '../ports/output/level_repository.dart';
import '../ports/output/saved_game_repository.dart';
import '../ports/output/session_listener.dart';
import '../services/current_player.dart';
import '../services/level_catalogs.dart';
import '../services/session_manager.dart';
import '../session/progress_owner.dart';
import '../session/start_result.dart';
import '../variants/playable_session.dart';
import '../variants/variant_registry.dart';

/// Continues one game of the current player: resumes its saved game when its
/// variant saves games and one is stored, or starts again its last level played
/// (FR-16, FR-19). A save whose level left the catalog, or that its codec
/// refuses, is discarded.
///
/// When the game is not the last one played and has nothing saved, an
/// endless game starts anew and a level game starts at its first level,
/// which is always unlocked (LEVEL-1).
class ContinueGameUseCase implements IContinueGameUseCase {
  /// Creates the use case.
  ContinueGameUseCase(
    ISavedGameRepository savedGames,
    ILevelRepository levels,
    LevelCatalogs catalogs,
    VariantRegistry registry,
    CurrentPlayer player,
    SessionManager sessions,
    IStartGameUseCase startGame,
  ) : _savedGames = savedGames,
      _levels = levels,
      _catalogs = catalogs,
      _registry = registry,
      _player = player,
      _sessions = sessions,
      _startGame = startGame;

  final ISavedGameRepository _savedGames;
  final ILevelRepository _levels;
  final LevelCatalogs _catalogs;
  final VariantRegistry _registry;
  final CurrentPlayer _player;
  final SessionManager _sessions;
  final IStartGameUseCase _startGame;

  @override
  Future<StartResult> execute(String gameId, ISessionListener output) async {
    final module = _registry.moduleFor(gameId);
    final owner = await _player.owner();
    if (module.savesGames && await _savedGames.hasSaved(owner, gameId)) {
      final saved = await _savedGames.load(owner, gameId);
      var levelDocument = '';
      if (module.hasLevels) {
        final catalog = await _catalogs.of(gameId);
        if (!catalog.contains(saved.levelId)) {
          await _savedGames.discard(owner, gameId);
          return _startGame.execute(
            gameId,
            await _levelToStart(owner, gameId, true),
            output,
          );
        }
        levelDocument = await _levels.documentOf(
          catalog.headerOf(saved.levelId),
        );
      }
      final IPlayableSession session;
      try {
        session = module.resumeSession(saved, levelDocument);
      } on InvalidValueError {
        // A save its codec refuses, such as one written before its format
        // changed, starts its level again instead of failing (FR-16).
        await _savedGames.discard(owner, gameId);
        return _startGame.execute(
          gameId,
          module.hasLevels ? saved.levelId : '',
          output,
        );
      }
      final view = _sessions.activate(session, owner, output, isResumed: true);
      await _savedGames.rememberLastPlayed(owner, (
        gameId: session.gameId,
        levelId: session.levelId,
      ));
      return StartResult.started(session.gameId, session.levelId, view);
    }
    return _startGame.execute(
      gameId,
      await _levelToStart(owner, gameId, module.hasLevels),
      output,
    );
  }

  /// The last level of [gameId] that [owner] played; its first level when
  /// another game was played last or that level left the catalog; empty for an
  /// endless game.
  Future<String> _levelToStart(
    ProgressOwner owner,
    String gameId,
    bool hasLevels,
  ) async {
    if (!hasLevels) {
      return '';
    }
    final catalog = await _catalogs.of(gameId);
    if (await _savedGames.hasLastPlayed(owner)) {
      final last = await _savedGames.lastPlayed(owner);
      if (last.gameId == gameId && catalog.contains(last.levelId)) {
        return last.levelId;
      }
    }
    return catalog.inOrder.first.id;
  }
}
