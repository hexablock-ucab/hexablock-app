/// The domain of HexaBlock Suite: the generic engine and the variants
/// (layer 1, ADR-0003).
library;

export 'src/core/board/board.dart';
export 'src/core/board/tile_color.dart';
export 'src/core/errors/invalid_value_error.dart';
export 'src/core/geometry/coordinate.dart';
export 'src/core/geometry/hex_topology.dart';
export 'src/core/geometry/shape.dart';
export 'src/core/geometry/topology.dart';
export 'src/core/geometry/topology_registry.dart';
export 'src/core/levels/level_catalog.dart';
export 'src/core/levels/level_header.dart';
export 'src/core/random/random_source.dart';
export 'src/core/rules/line_clear_rule.dart';
export 'src/core/rules/mergeable.dart';
export 'src/core/rules/slide_merge_rule.dart';
