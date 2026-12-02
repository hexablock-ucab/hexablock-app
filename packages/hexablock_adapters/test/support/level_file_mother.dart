import 'dart:convert';
import 'dart:io';

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// Object Mother of level files (AGENTS.md §5).
///
/// It reads the real bundled level files and the invalid fixtures of
/// `hexablock-api`, and builds documents in named states (without a field).
/// It also holds the mappers wired as the composition root wires them.
abstract final class LevelFileMother {
  static const String _bundled = '../../app/assets/levels';
  static const String _fixtures = 'test/fixtures/invalid-levels';

  static TopologyRegistry _topologies() =>
      TopologyRegistry()..register(HexTopology());

  /// The Hexa Fit mapper, wired with the hexagonal topology.
  static FitLevelMapper fitMapper() =>
      FitLevelMapper(_topologies(), const LevelMapper());

  /// The Hexa Sort mapper, wired with the hexagonal topology.
  static SortLevelMapper sortMapper() =>
      SortLevelMapper(_topologies(), const LevelMapper());

  /// Every bundled level file of [gameId], by file name, in name order.
  static Map<String, String> bundled(String gameId) {
    final files =
        Directory('$_bundled/$gameId')
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.json'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    return {
      for (final f in files) f.uri.pathSegments.last: f.readAsStringSync(),
    };
  }

  /// The invalid fixture [name] of `hexablock-api`.
  static String fixture(String name) =>
      File('$_fixtures/$name').readAsStringSync();

  /// The first bundled Hexa Fit level without the top-level field [field].
  static String fitWithout(String field) {
    final level =
        jsonDecode(bundled('hexa-fit').values.first) as Map<String, Object?>;
    return jsonEncode(Map.of(level)..remove(field));
  }

  /// The first bundled Hexa Fit level with [field] set to [value].
  static String fitWith(String field, Object? value) {
    final level =
        jsonDecode(bundled('hexa-fit').values.first) as Map<String, Object?>;
    return jsonEncode(Map.of(level)..[field] = value);
  }
}
