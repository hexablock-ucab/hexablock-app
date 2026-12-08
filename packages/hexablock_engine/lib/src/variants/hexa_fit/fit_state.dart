import '../../core/board/board.dart';
import '../../core/errors/invalid_value_error.dart';
import '../../core/geometry/coordinate.dart';
import '../../core/memento/snapshotable.dart';
import '../../core/pieces/piece_source.dart';
import 'fit_piece.dart';

part 'fit_snapshot.dart';

/// The state of a Hexa Fit game (FR-41 to FR-43, FR-45, FIT-4).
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

  /// [piece] turned by [steps]; one move per step (FIT-4). Refuses a piece
  /// that is not free (check `hexa-fit-rotate-off-board`, FIT-7) and fewer
  /// than 1 step (check `rotation-steps`), so the moves only grow.
  FitState withRotated(int piece, int steps) {
    if (_find(piece) == null || isPlaced(piece)) {
      throw InvalidValueError(
        'piece $piece is not off the board',
        'hexa-fit-rotate-off-board',
      );
    }
    if (steps < 1) {
      throw InvalidValueError(
        'a rotation needs at least one step, not $steps',
        'rotation-steps',
      );
    }
    return FitState._(
      _board,
      [for (final p in _pieces) p.id == piece ? p.rotated(steps) : p],
      _placements,
      _moves + steps,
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

  FitPiece _piece(int id) =>
      _find(id) ?? (throw StateError('piece $id is not in this level'));
}
