import '../ports/input/continue_game_use_case.dart';
import '../ports/input/start_game_use_case.dart';
import '../ports/output/saved_game_repository.dart';
import '../ports/output/session_listener.dart';
import '../services/session_manager.dart';
import '../session/start_result.dart';
import '../variants/variant_registry.dart';

/// Continues the last game played: resumes a saved game when supported and
/// present, or restarts the last level otherwise (FR-16, FR-19).
class ContinueGameUseCase implements IContinueGameUseCase {
  /// Creates the use case.
  ContinueGameUseCase(
    ISavedGameRepository savedGames,
    VariantRegistry registry,
    SessionManager sessions,
    IStartGameUseCase startGame,
  ) : _savedGames = savedGames,
      _registry = registry,
      _sessions = sessions,
      _startGame = startGame;

  final ISavedGameRepository _savedGames;
  final VariantRegistry _registry;
  final SessionManager _sessions;
  final IStartGameUseCase _startGame;

  @override
  Future<StartResult> execute(ISessionListener output) async {
    if (!await _savedGames.hasLastPlayed()) {
      throw StateError('no last played game to continue');
    }
    final last = await _savedGames.lastPlayed();
    final module = _registry.moduleFor(last.gameId);
    if (module.savesGames && await _savedGames.hasSaved(last.gameId)) {
      final saved = await _savedGames.load(last.gameId);
      final session = module.resumeSession(saved);
      final view = _sessions.activate(session, output);
      return StartResult.started(view);
    }
    return _startGame.execute(last.gameId, last.levelId, output);
  }
}
