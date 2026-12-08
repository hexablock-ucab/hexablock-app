/// Optional capability: undo the last move (C-21, FR-45, FR-66, FR-37,
/// FR-56).
abstract interface class IUndoable {
  /// Whether there is a move to undo.
  bool get canUndo;

  /// Undoes the last move and answers whether the state was restored.
  bool undo();
}
