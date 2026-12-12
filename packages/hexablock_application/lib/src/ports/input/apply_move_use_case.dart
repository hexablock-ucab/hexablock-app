import '../../session/move_result.dart';
import '../../session/player_intent.dart';

/// Play one move in the active game (assignment §3.4, §3.5; FR-03, FR-06,
/// FR-08).
abstract interface class IApplyMoveUseCase {
  /// Submits [intent] to the active session and handles end-of-game progress.
  Future<MoveResult> execute(PlayerIntent intent);
}
