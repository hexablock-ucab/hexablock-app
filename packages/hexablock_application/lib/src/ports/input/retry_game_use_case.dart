import '../../session/start_result.dart';
import '../output/session_listener.dart';

/// Play again: retry/reset the active level or start a fresh endless game
/// (FR-06, FR-07).
abstract interface class IRetryGameUseCase {
  /// Starts the active game and level again with a new seed, attaching
  /// [output].
  Future<StartResult> execute(ISessionListener output);
}
