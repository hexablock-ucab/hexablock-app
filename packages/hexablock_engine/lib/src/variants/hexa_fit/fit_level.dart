import '../../core/board/board.dart';
import '../../core/errors/invalid_value_error.dart';
import '../../core/geometry/coordinate.dart';
import '../../core/geometry/shape.dart';
import '../../core/geometry/topology.dart';
import '../../core/geometry/topology_registry.dart';
import '../../core/levels/level_header.dart';
import '../../core/pieces/fixed_piece_source.dart';
import '../../core/pieces/piece_source.dart';
import 'fit_piece.dart';

part 'fit_level_builder.dart';

/// A Hexa Fit level: a closed figure and the pieces that cover it (FR-40,
/// FIT-1, FIT-3).
///
/// An entity: its identity is the id of its header, which stays the same
/// across versions. It protects its own rules: the constructor checks F1
/// (no holes), F3 and F4 and names the failed check. Only
/// [FitLevelBuilder], in this library, creates it.
class FitLevel {
  FitLevel._(
    LevelHeader header,
    ITopology topology,
    Shape figure,
    List<FitPiece> pieces,
    int parMoves,
    int parSeconds,
  ) : _header = header,
      _topology = topology,
      _figure = figure,
      _pieces = List.unmodifiable(pieces),
      _parMoves = parMoves,
      _parSeconds = parSeconds {
    if (figure.hasHoles) {
      throw InvalidValueError('the figure has a hole', 'F1');
    }
    if (pieces.isEmpty) {
      throw InvalidValueError('a Hexa Fit level needs a piece', 'F3');
    }
    if (pieces.toSet().length != pieces.length) {
      throw InvalidValueError('two pieces share an id', 'piece-id');
    }
    final area = pieces.fold<int>(0, (sum, piece) => sum + piece.size);
    if (area != figure.size) {
      throw InvalidValueError(
        'the pieces cover $area cells and the figure has ${figure.size}',
        'F3',
      );
    }
    if (parMoves < pieces.length) {
      throw InvalidValueError(
        'par moves $parMoves is below the ${pieces.length} pieces',
        'F4',
      );
    }
    if (parSeconds < 1) {
      throw InvalidValueError(
        'par seconds $parSeconds is below 1',
        'par-seconds',
      );
    }
  }

  final LevelHeader _header;
  final ITopology _topology;
  final Shape _figure;
  final List<FitPiece> _pieces;
  final int _parMoves;
  final int _parSeconds;

  /// The empty board in the shape of the figure, in the level's topology.
  Board<int> emptyBoard() =>
      BoardBuilder<int>(_topology).cells(_figure.cells).build();

  /// The pieces of the level, in order, as a fixed list.
  IPieceSource<FitPiece> pieceSource() => FixedPieceSource(_pieces);

  /// The moves of the par (FIT-3).
  int get parMoves => _parMoves;

  /// The seconds of the par (FIT-3).
  int get parSeconds => _parSeconds;

  /// The stars of a solved level (FIT-3): one, plus one for each par met.
  int starsFor(int moves, int seconds) =>
      1 + (moves <= _parMoves ? 1 : 0) + (seconds <= _parSeconds ? 1 : 0);

  @override
  bool operator ==(Object other) =>
      other is FitLevel && other._header.id == _header.id;

  @override
  int get hashCode => _header.id.hashCode;
}
