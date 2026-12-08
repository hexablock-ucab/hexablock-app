part of 'fit_state.dart';

/// The memento of Hexa Fit (FIT-4, FR-45): the board, the placements and
/// the pieces in their orientation.
///
/// No move count and no clock: undo and redo never change them. Only
/// [FitState], in this library, reads it; the history keeps it without
/// reading it.
class FitSnapshot {
  /// A snapshot of [board], [placements] and [pieces].
  FitSnapshot(
    Board<int> board,
    Map<int, Coordinate> placements,
    List<FitPiece> pieces,
  ) : _board = board,
      _placements = Map.unmodifiable(placements),
      _pieces = List.unmodifiable(pieces);

  final Board<int> _board;
  final Map<int, Coordinate> _placements;
  final List<FitPiece> _pieces;

  /// The board captured in this snapshot, for saving undo/redo history (FR-16).
  Board<int> get board => _board;

  /// The placed piece origins captured in this snapshot (FR-16).
  Map<int, Coordinate> get placements => _placements;

  /// Every piece in its orientation at the moment of capture (FR-16).
  List<FitPiece> get pieces => _pieces;
}
