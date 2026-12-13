import 'package:hexablock_engine/hexablock_engine.dart';

import '../../levels/json_fields.dart';
import '../../levels/level_dto.dart';
import '../../levels/level_mapper.dart';

/// Level document to [FitLevel], through a new [FitLevelBuilder] per level so
/// every check of the format runs (FR-04, FR-14, ADR-0006).
class FitLevelMapper {
  /// Creates the mapper.
  const FitLevelMapper(this._topologies, this._levels);

  final TopologyRegistry _topologies;
  final LevelMapper _levels;

  /// The topology resolved for [document].
  ITopology topologyOf(String document) =>
      _topologies.resolve(_levels.parse(document).topology);

  /// The cell shape of the already parsed [dto].
  ITopology topologyIn(LevelDto dto) => _topologies.resolve(dto.topology);

  /// The checked level of [document].
  FitLevel toLevel(String document) => levelIn(_levels.parse(document));

  /// The checked level of the already parsed [dto].
  FitLevel levelIn(LevelDto dto) {
    final shape = JsonFields(dto.board, 'board').object('shape');
    if (shape.string('kind') != 'cells') {
      throw const FormatException(
        'a Hexa Fit figure must be board.shape of kind "cells"',
      );
    }
    final payload = JsonFields(dto.payload, 'payload');
    final par = payload.object('par');
    final builder = FitLevelBuilder(_topologies)
        .withHeader(_levels.toHeader(dto))
        .withTopology(dto.topology)
        .withFigure(_coordinates(shape.integerLists('cells')))
        .withPar(par.integer('moves'), par.integer('seconds'));
    for (final piece in payload.objects('pieces')) {
      builder.withPiece(_coordinates(piece.integerLists('cells')));
    }
    return builder.build();
  }

  static List<Coordinate> _coordinates(List<List<int>> cells) => [
    for (final c in cells) Coordinate(c),
  ];
}
