/// Optional capability: redo an undone move (C-21, FR-45).
abstract interface class IRedoable {
  /// Whether there is an undone move to redo.
  bool get canRedo;

  /// Redoes the last undone move and answers whether the state was restored.
  bool redo();
}
