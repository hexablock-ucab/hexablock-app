import '../../session/player_intent.dart';

/// Answers whether [intent] would be accepted by the active game without
/// applying it (FR-32, FR-41, C-20, C-22).
abstract interface class ICanApplyMoveUseCase {
  /// Whether [intent] fits and is valid in the active session right now.
  bool execute(PlayerIntent intent);
}
