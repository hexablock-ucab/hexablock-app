import '../../core/errors/invalid_value_error.dart';
import '../../core/geometry/coordinate.dart';
import '../../core/geometry/shape.dart';
import '../../core/geometry/topology.dart';
import '../../core/geometry/topology_registry.dart';
import '../../core/levels/level_header.dart';
import 'fit_piece.dart';

part 'fit_level_builder.dart';

/// A Hexa Fit level: the closed figure to cover and the pieces that cover it
/// (FR-40, FIT-1, FIT-3).
///
/// Its identity is `header.id`. Only [FitLevelBuilder], which runs the checks
/// of the level format, creates it.
class FitLevel {
  FitLevel._({
    required this.header,
    required this.topology,
    required Set<Coordinate> figure,
    required List<FitPiece> pieces,
    required this.parMoves,
    required this.parSeconds,
  }) : figure = Set.unmodifiable(figure),
       pieces = List.unmodifiable(pieces);

  /// What every level shares.
  final LevelHeader header;

  /// The topology the level file declares.
  final ITopology topology;

  /// The cells to cover.
  final Set<Coordinate> figure;

  /// The pieces, with ids 0 to `pieces.length - 1`.
  final List<FitPiece> pieces;

  /// The move par of FIT-3.
  final int parMoves;

  /// The time par of FIT-3, in whole seconds.
  final int parSeconds;
}
