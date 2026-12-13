import '../ports/input/play_next_level_use_case.dart';
import '../ports/output/session_listener.dart';
import '../services/game_starter.dart';
import '../services/level_catalogs.dart';
import '../services/session_manager.dart';
import '../session/start_result.dart';

/// Starts the level following the active session's level (FR-06, LEVEL-1).
class PlayNextLevelUseCase implements IPlayNextLevelUseCase {
  /// Creates the use case.
  PlayNextLevelUseCase(
    SessionManager sessions,
    LevelCatalogs catalogs,
    GameStarter starter,
  ) : _sessions = sessions,
      _catalogs = catalogs,
      _starter = starter;

  final SessionManager _sessions;
  final LevelCatalogs _catalogs;
  final GameStarter _starter;

  @override
  Future<StartResult> execute(ISessionListener output) async {
    final active = _sessions.active;
    final catalog = await _catalogs.of(active.gameId);
    final next = catalog.nextAfter(active.levelId);
    return _starter.start(active.gameId, next.id, output);
  }
}
