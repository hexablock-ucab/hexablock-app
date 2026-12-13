import 'package:hexablock_engine/hexablock_engine.dart';

import '../ports/input/start_game_use_case.dart';
import '../ports/output/level_repository.dart';
import '../ports/output/progress_repository.dart';
import '../ports/output/saved_game_repository.dart';
import '../ports/output/session_listener.dart';
import '../services/best_results.dart';
import '../services/current_player.dart';
import '../services/level_catalogs.dart';
import '../services/session_manager.dart';
import '../session/progress_owner.dart';
import '../session/start_result.dart';
import '../variants/playable_session.dart';
import '../variants/variant_module.dart';
import '../variants/variant_registry.dart';

/// Starts a new game session for any variant (FR-03, FR-19, LEVEL-1, NFR-05).
/// The saved game it replaces is over, so its score counts (RANK-4).
class StartGameUseCase implements IStartGameUseCase {
  /// Creates the use case.
  StartGameUseCase(
    VariantRegistry registry,
    ILevelRepository levels,
    LevelCatalogs catalogs,
    IProgressRepository progress,
    BestResults results,
    ISavedGameRepository savedGames,
    IClock clock,
    CurrentPlayer player,
    SessionManager sessions,
  ) : _registry = registry,
      _levels = levels,
      _catalogs = catalogs,
      _progress = progress,
      _results = results,
      _savedGames = savedGames,
      _clock = clock,
      _player = player,
      _sessions = sessions;

  final VariantRegistry _registry;
  final ILevelRepository _levels;
  final LevelCatalogs _catalogs;
  final IProgressRepository _progress;
  final BestResults _results;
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
    final owner = await _player.owner();
    var levelDocument = '';
    if (module.hasLevels) {
      final catalog = await _catalogs.of(gameId);
      final records = await _progress.allOf(owner, gameId);
      final completed = {for (final record in records) record.levelId};
      if (!catalog.isUnlocked(levelId, completed)) {
        return const StartResult.locked();
      }
      levelDocument = await _levels.documentOf(catalog.headerOf(levelId));
    }

    final seed = _clock.now.microsecondsSinceEpoch & 0xFFFFFFFF;
    final session = module.startSession(levelDocument, seed);
    final view = _sessions.activate(session, owner, output);
    final newBest = await _scoreOfTheDiscarded(module, owner);
    await _savedGames.discard(owner, gameId);
    return StartResult.started(gameId, levelId, view, newBest: newBest);
  }

  /// Records the result of the saved game that the new one replaces, as when
  /// the player loses it (RANK-4), and answers its statistics when it is a new
  /// best. A level in progress earns no result, since only a win does.
  Future<Map<String, int>> _scoreOfTheDiscarded(
    IVariantModule module,
    ProgressOwner owner,
  ) async {
    const none = <String, int>{};
    if (module.hasLevels ||
        !module.savesGames ||
        !await _savedGames.hasSaved(owner, module.gameId)) {
      return none;
    }
    final IPlayableSession discarded;
    try {
      discarded = module.resumeSession(
        await _savedGames.load(owner, module.gameId),
      );
    } on InvalidValueError {
      // A save its codec refuses has no score to read.
      return none;
    }
    if (!discarded.earnsResult) {
      return none;
    }
    final result = discarded.resultAt(_clock.now);
    return await _results.keepIfBest(owner, discarded, result)
        ? result.stats
        : none;
  }
}
