import '../capabilities/redoable.dart';
import '../capabilities/undoable.dart';
import '../engine/restorable.dart';
import '../errors/invalid_value_error.dart';
import '../events/change_cause.dart';
import '../events/state_change.dart';
import '../events/state_listener.dart';
import 'snapshotable.dart';

part 'redoable_snapshot_history.dart';

/// The undo history (GoF Memento: caretaker; GoF Observer: concrete
/// observer; FR-45, FR-66, FIT-4, SCORE-2, MERGE-4, C-21).
///
/// It listens to the engine and refreshes the latest state on every change,
/// restores included. On `moveApplied` it also keeps `before.toSnapshot()`,
/// dropping the oldest beyond its limit. [undo] restores
/// `latest.restoredFrom(last snapshot)` into the engine. It never reads a
/// snapshot.
class SnapshotHistory<
  TState extends ISnapshotable<TState, TSnapshot>,
  TSnapshot
>
    implements IUndoable, IStateListener<TState> {
  /// A history of [target] that starts at [initial]; [limit] >= 1 when given
  /// (check `history-limit`), and without it the history is unlimited.
  SnapshotHistory(IRestorable<TState> target, TState initial, [int? limit])
    : _target = target,
      _latest = initial,
      _limit = limit {
    if (limit != null && limit < 1) {
      throw InvalidValueError(
        'a history keeps at least one snapshot, not $limit',
        'history-limit',
      );
    }
  }

  /// A history restored from a saved game with [past] snapshots already
  /// recorded (FR-16, FR-45); refuses a [limit] below 1 or smaller than
  /// `past.length` (check `history-limit`).
  SnapshotHistory.restored(
    IRestorable<TState> target,
    TState initial,
    List<TSnapshot> past, [
    int? limit,
  ]) : _target = target,
       _latest = initial,
       _limit = limit {
    if (limit != null && (limit < 1 || past.length > limit)) {
      throw InvalidValueError(
        'history limit $limit cannot hold ${past.length} snapshots',
        'history-limit',
      );
    }
    _past.addAll(past);
  }

  final IRestorable<TState> _target;
  final int? _limit;
  final List<TSnapshot> _past = [];
  TState _latest;

  /// The recorded undo snapshots, oldest first, for saving a game (FR-16).
  List<TSnapshot> get past => List.unmodifiable(_past);

  @override
  bool get canUndo => _past.isNotEmpty;

  @override
  void onStateChanged(StateChange<TState> change) {
    _latest = change.after;
    if (change.cause != ChangeCause.moveApplied) {
      return;
    }
    _past.add(change.before.toSnapshot());
    final limit = _limit;
    if (limit != null && _past.length > limit) {
      _past.removeAt(0);
    }
  }

  /// Restores the state before the last move and answers whether the engine
  /// took the restore; when it does not (a paused or finished game), the
  /// snapshot stays.
  @override
  bool undo() {
    if (!canUndo) {
      return false;
    }
    final snapshot = _past.removeLast();
    if (!_restored(snapshot)) {
      _past.add(snapshot);
      return false;
    }
    return true;
  }

  // Whether the engine took the restore: it notifies `restored`, which
  // replaces the latest state.
  bool _restored(TSnapshot snapshot) {
    final before = _latest;
    _target.restore(before.restoredFrom(snapshot));
    return !identical(_latest, before);
  }
}
