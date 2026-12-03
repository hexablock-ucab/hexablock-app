part of 'snapshot_history.dart';

/// A history that also redoes (GoF Memento: caretaker; FR-45, FIT-4).
///
/// [undo] pushes the snapshot of the state before the undo onto the future
/// stack; [redo] restores it; a change with cause `moveApplied` clears the
/// future. Unlimited.
class RedoableSnapshotHistory<
  TState extends ISnapshotable<TState, TSnapshot>,
  TSnapshot
>
    extends SnapshotHistory<TState, TSnapshot>
    implements IRedoable {
  /// A history of [target] that starts at [initial].
  RedoableSnapshotHistory(super.target, super.initial);

  final List<TSnapshot> _future = [];

  @override
  bool get canRedo => _future.isNotEmpty;

  @override
  void onStateChanged(StateChange<TState> change) {
    super.onStateChanged(change);
    if (change.cause == ChangeCause.moveApplied) {
      _future.clear();
    }
  }

  @override
  void undo() {
    if (!canUndo) {
      return;
    }
    final pastBefore = _past.length;
    _future.add(_latest.toSnapshot());
    super.undo();
    if (_past.length == pastBefore) {
      _future.removeLast();
    }
  }

  /// Restores the state the last undo left; when the engine does not take
  /// the restore, both stacks stay as they were.
  @override
  void redo() {
    if (!canRedo) {
      return;
    }
    final snapshot = _future.removeLast();
    _past.add(_latest.toSnapshot());
    if (!_restored(snapshot)) {
      _past.removeLast();
      _future.add(snapshot);
    }
  }
}
