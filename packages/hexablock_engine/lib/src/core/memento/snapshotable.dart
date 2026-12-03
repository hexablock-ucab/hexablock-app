/// A state that exports what undo must bring back and rebuilds itself from
/// it (GoF Memento: originator; C-19f, C-06, FIT-4, SCORE-2, MERGE-4).
///
/// [TSelf] is the state type itself, so [restoredFrom] answers the concrete
/// state without a cast; the bound that enforces it sits on the consumer,
/// `SnapshotHistory`. What the snapshot leaves out is kept from the current
/// state.
abstract interface class ISnapshotable<TSelf, TSnapshot> {
  /// What undo must bring back of this state.
  TSnapshot toSnapshot();

  /// This state with what [snapshot] kept brought back.
  TSelf restoredFrom(TSnapshot snapshot);
}
