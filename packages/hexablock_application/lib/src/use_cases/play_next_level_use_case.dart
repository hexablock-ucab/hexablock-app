import '../ports/input/play_next_level_use_case.dart';
import '../ports/input/start_game_use_case.dart';
import '../ports/output/session_listener.dart';
import '../services/level_catalogs.dart';
import '../services/session_manager.dart';
import '../session/start_result.dart';

/// Starts the level following the active session's level (FR-06, LEVEL-1).
class PlayNextLevelUseCase implements IPlayNextLevelUseCase {
  /// Creates the use case.
  PlayNextLevelUseCase(
    SessionManager sessions,
    LevelCatalogs catalogs,
    IStartGameUseCase startGame,
  ) : _sessions = sessions,
      _catalogs = catalogs,
      _startGame = startGame;

  final SessionManager _sessions;
  final LevelCatalogs _catalogs;
  final IStartGameUseCase _startGame;

  @override
  Future<StartResult> execute(ISessionListener output) async {
    final active = _sessions.active;
    final catalog = await _catalogs.of(active.gameId);
    final next = catalog.nextAfter(active.levelId);
    return _startGame.execute(active.gameId, next.id, output);
  }
}
