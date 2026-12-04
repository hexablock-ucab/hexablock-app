import '../../session/start_result.dart';
import '../output/session_listener.dart';

/// Play the next level after completing one (FR-06, LEVEL-1).
abstract interface class IPlayNextLevelUseCase {
  /// Starts the level following the active session's level, attaching [output].
  Future<StartResult> execute(ISessionListener output);
}
