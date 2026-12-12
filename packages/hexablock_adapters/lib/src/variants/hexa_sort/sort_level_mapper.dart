import 'package:hexablock_engine/hexablock_engine.dart';

import '../../levels/json_fields.dart';
import '../../levels/level_mapper.dart';

/// Level document to [SortLevel], through a new [SortLevelBuilder] per level
/// so every check of the format runs (FR-04, FR-14, ADR-0006).
class SortLevelMapper {
  /// Creates the mapper.
  const SortLevelMapper(this._topologies, this._levels);

  final TopologyRegistry _topologies;
  final LevelMapper _levels;

  /// The topology resolved for [document].
  ITopology topologyOf(String document) =>
      _topologies.resolve(_levels.parse(document).topology);

  /// The checked level of [document].
  SortLevel toLevel(String document) {
    final dto = _levels.parse(document);
    final shape = JsonFields(dto.board, 'board').object('shape');
    if (shape.string('kind') != 'regular') {
      throw const FormatException(
        'a Hexa Sort board must be board.shape of kind "regular"',
      );
    }
    final payload = JsonFields(dto.payload, 'payload');
    final tray = payload.object('tray');
    final size = tray.object('stackSize');
    final thresholds = payload.integers('moveThresholds');
    if (thresholds.length != 2) {
      throw const FormatException(
        'payload.moveThresholds must hold two integers',
      );
    }
    return SortLevelBuilder(_topologies)
        .withHeader(_levels.toHeader(dto))
        .withTopology(dto.topology)
        .withBoard(shape.integer('radius'))
        .withGoal(payload.integer('goal'))
        .withTray(
          tray.integer('seed'),
          [for (final name in tray.strings('colors')) _color(name)],
          size.integer('min'),
          size.integer('max'),
        )
        .withThresholds(thresholds[0], thresholds[1])
        .build();
  }

  static TileColor _color(String name) {
    for (final color in TileColor.values) {
      if (color.name == name) {
        return color;
      }
    }
    throw InvalidValueError(
      '"$name" is not a color of the palette',
      'payload.tray.colors',
    );
  }
}
