/// Redo an undone move when the active game supports it (FR-45).
abstract interface class IRedoMoveUseCase {
  /// Redoes one move while playing; answers whether state was restored.
  bool execute();
}
