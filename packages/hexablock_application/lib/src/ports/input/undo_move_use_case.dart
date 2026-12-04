/// Undo the last move when the active game supports it (FR-37, FR-45, FR-56,
/// FR-66).
abstract interface class IUndoMoveUseCase {
  /// Undoes one move while playing; answers whether state was restored.
  bool execute();
}
