part of 'merge_state.dart';

/// Opaque snapshot of a Hexa Merge state (GoF Memento: memento; FR-66,
/// MERGE-4, SCORE-2).
///
/// Only [MergeState] can construct or read its fields; the caretaker
/// (`SnapshotHistory`) holds it without inspecting its contents.
class MergeSnapshot {
  const MergeSnapshot._(
    this._board,
    this._score,
    this._sourceCursor,
    this._targetReached,
  );

  final Board<NumberTile> _board;
  final int _score;
  final int _sourceCursor;
  final bool _targetReached;
}
