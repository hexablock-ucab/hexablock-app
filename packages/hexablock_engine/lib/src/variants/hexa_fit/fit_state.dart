import '../../core/board/board.dart';
import '../../core/errors/invalid_value_error.dart';
import '../../core/geometry/coordinate.dart';
import '../../core/memento/snapshotable.dart';
import '../../core/pieces/piece_source.dart';
import 'fit_piece.dart';

part 'fit_snapshot.dart';

/// The state of a Hexa Fit game (FR-16, FR-41 to FR-43, FR-45, FIT-4, FIT-8).
///
/// The board covered by piece ids, every piece in its current orientation,
/// the placements (piece id → origin cell) and the move count. Each
/// transition returns a new state and adds its moves: 1, or the rotation
/// steps. A piece is either placed or free, the board holds exactly the
/// cells of the placed pieces, and the moves only grow: a transition that
/// would break this raises an [InvalidValueError] with the check of the
/// move's own rejection, so the moves validate first and never reach it.
class FitState implements ISnapshotable<FitState, FitSnapshot> {
  FitState._(
    Board<int> board,
    List<FitPiece> pieces,
    Map<int, Coordinate> placements,
    int moves,
  ) : _board = board,
      _pieces = List.unmodifiable(pieces),
      _placements = Map.unmodifiable(placements),
      _moves = moves;

  /// Restores a saved state (FR-16); refuses negative [moves] (`fit-moves`),
  /// an empty piece list (`fit-pieces`), an unknown placed piece id
  /// (`fit-placements`), or a board that does not match [placements]
  /// (`fit-board`).
  factory FitState.restore(
    Board<int> board,
    List<FitPiece> pieces,
    Map<int, Coordinate> placements,
    int moves,
  ) {
    if (moves < 0) {
      throw InvalidValueError('moves $moves is below 0', 'fit-moves');
    }
    if (pieces.isEmpty) {
      throw InvalidValueError(
        'a Hexa Fit state needs at least one piece',
        'fit-pieces',
      );
    }
    final byId = {for (final piece in pieces) piece.id: piece};
    if (byId.length != pieces.length) {
      throw InvalidValueError('two pieces share an id', 'fit-pieces');
    }
    final expectedOccupied = <Coordinate, int>{};
    for (final entry in placements.entries) {
      final piece = byId[entry.key];
      if (piece == null) {
        throw InvalidValueError(
          'placed piece ${entry.key} is not in this level',
          'fit-placements',
        );
      }
      for (final cell in piece.cellsAt(entry.value)) {
        if (!board.contains(cell) || expectedOccupied.containsKey(cell)) {
          throw InvalidValueError(
            'placement of piece ${entry.key} does not fit on the board',
            'fit-board',
          );
        }
        expectedOccupied[cell] = entry.key;
      }
    }
    final actualOccupied = board.occupied;
    if (actualOccupied.length != expectedOccupied.length ||
        expectedOccupied.entries.any((e) => actualOccupied[e.key] != e.value)) {
      throw InvalidValueError(
        'board occupancy does not match piece placements',
        'fit-board',
      );
    }
    return FitState._(board, pieces, placements, moves);
  }

  /// A new game on [board] with every piece of [source], all free (FR-40).
  static FitState start(Board<int> board, IPieceSource<FitPiece> source) {
    final pieces = <FitPiece>[];
    var rest = source;
    while (!rest.isExhausted) {
      final draw = rest.next();
      pieces.add(draw.piece);
      rest = draw.rest;
    }
    return FitState._(board, pieces, const {}, 0);
  }

  final Board<int> _board;
  final List<FitPiece> _pieces;
  final Map<int, Coordinate> _placements;
  final int _moves;

  /// The figure, each covered cell holding the id of its piece.
  Board<int> get board => _board;

  /// The moves so far (FIT-4).
  int get moves => _moves;

  /// Every piece of the level in its current orientation, for saving (FR-16).
  List<FitPiece> get pieces => _pieces;

  /// Placed piece ids mapped to their origin coordinate, for saving (FR-16).
  Map<int, Coordinate> get placements => _placements;

  /// Whether [piece] is on the board.
  bool isPlaced(int piece) => _placements.containsKey(piece);

  /// The pieces off the board, in their current orientation.
  List<FitPiece> get freePieces =>
      List.unmodifiable(_pieces.where((p) => !isPlaced(p.id)));

  /// Whether the figure is fully covered (FR-43).
  bool get isCovered => _board.isFull;

  /// Whether [piece] is free and fits with its origin at [at]: every cell
  /// on the figure and empty (FR-41).
  bool canPlace(int piece, Coordinate at) {
    final found = _find(piece);
    return found != null &&
        !isPlaced(piece) &&
        _board.canPlace(found.cellsAt(at));
  }

  /// Whether [piece] is on the board and fits at a different origin [at] once
  /// vacated from its current cells (FR-41, FIT-8).
  bool canRelocate(int piece, Coordinate at) {
    final found = _find(piece);
    final current = _placements[piece];
    return found != null &&
        current != null &&
        current != at &&
        _board.withoutCells(found.cellsAt(current)).canPlace(found.cellsAt(at));
  }

  /// [piece] placed with its origin at [at]; one move. Refuses a piece
  /// that [canPlace] rejects (check `hexa-fit-cannot-place`).
  FitState withPlaced(int piece, Coordinate at) {
    if (!canPlace(piece, at)) {
      throw InvalidValueError(
        'piece $piece cannot be placed at $at',
        'hexa-fit-cannot-place',
      );
    }
    return FitState._(
      _board.withCells({
        for (final cell in _piece(piece).cellsAt(at)) cell: piece,
      }),
      _pieces,
      {..._placements, piece: at},
      _moves + 1,
    );
  }

  /// [piece] moved from its current placement to [at]; one move (FIT-8).
  /// Refuses a relocation that [canRelocate] rejects (check
  /// `hexa-fit-cannot-place`).
  FitState withRelocated(int piece, Coordinate at) {
    if (!canRelocate(piece, at)) {
      throw InvalidValueError(
        'piece $piece cannot be relocated to $at',
        'hexa-fit-cannot-place',
      );
    }
    final current = _placements[piece]!;
    final p = _piece(piece);
    final vacated = _board.withoutCells(p.cellsAt(current));
    return FitState._(
      vacated.withCells({for (final cell in p.cellsAt(at)) cell: piece}),
      _pieces,
      {..._placements, piece: at},
      _moves + 1,
    );
  }

  /// [piece] taken off the board; one move. Refuses a piece that is not
  /// placed (check `hexa-fit-not-placed`).
  FitState withLifted(int piece) {
    final at = _placements[piece];
    if (at == null) {
      throw InvalidValueError(
        'piece $piece is not on the board',
        'hexa-fit-not-placed',
      );
    }
    return FitState._(
      _board.withoutCells(_piece(piece).cellsAt(at)),
      _pieces,
      {..._placements}..remove(piece),
      _moves + 1,
    );
  }

  /// [piece] turned by [steps] in either direction; one move per 60° step
  /// (FIT-2, FIT-4). Refuses a piece that is not free (check
  /// `hexa-fit-rotate-off-board`, FIT-7) and zero steps (check
  /// `rotation-steps`), so the moves only grow.
  FitState withRotated(int piece, int steps) {
    if (_find(piece) == null || isPlaced(piece)) {
      throw InvalidValueError(
        'piece $piece is not off the board',
        'hexa-fit-rotate-off-board',
      );
    }
    if (steps == 0) {
      throw InvalidValueError(
        'a rotation needs at least one step, not $steps',
        'rotation-steps',
      );
    }
    return FitState._(
      _board,
      [for (final p in _pieces) p.id == piece ? p.rotated(steps) : p],
      _placements,
      _moves + steps.abs(),
    );
  }

  @override
  FitSnapshot toSnapshot() => FitSnapshot(_board, _placements, _pieces);

  /// The board, placements and pieces of [snapshot]; the moves stay, because
  /// undo and redo never change them (FIT-4).
  @override
  FitState restoredFrom(FitSnapshot snapshot) => FitState._(
    snapshot._board,
    snapshot._pieces,
    snapshot._placements,
    _moves,
  );

  FitPiece? _find(int id) {
    for (final piece in _pieces) {
      if (piece.id == id) {
        return piece;
      }
    }
    return null;
  }

  FitPiece _piece(int id) => _find(id)!;
}
