import 'dart:convert';

import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// Encodes and decodes [MergeState] as JSON for saved games (FR-16, NFR-05).
class MergeStateMapper implements IStateCodec<MergeState> {
  /// Creates the codec over [topology], [random] and [fourPerHundred].
  MergeStateMapper(
    ITopology topology,
    IRandomSource random, [
    int fourPerHundred = 10,
  ]) : _topology = topology,
       _random = random,
       _fourPerHundred = fourPerHundred;

  final ITopology _topology;
  final IRandomSource _random;
  final int _fourPerHundred;

  @override
  String encode(MergeState state) => jsonEncode({
    'cells': [for (final c in state.board.coordinates) _encodeCoord(c)],
    'tiles': [
      for (final entry in state.board.occupied.entries)
        {'at': _encodeCoord(entry.key), 'value': entry.value.value},
    ],
    'score': state.score,
    'target': state.target.value,
    'targetReached': state.targetReached,
    'cursor': state.sourceCursor,
  });

  @override
  MergeState decode(String payload) {
    final map = _decodeObject(payload, 'merge-state');
    final cells = _decodeCoords(map['cells'], 'merge-state');
    final rawTiles = map['tiles'];
    if (rawTiles is! List<Object?>) {
      throw InvalidValueError('tiles must be a JSON list', 'merge-state');
    }
    final score = _requireInt(map['score'], 'score', 'merge-state');
    final targetValue = _requireInt(map['target'], 'target', 'merge-state');
    final targetReached = map['targetReached'];
    if (targetReached is! bool) {
      throw InvalidValueError('targetReached must be a boolean', 'merge-state');
    }
    final cursor = _requireInt(map['cursor'], 'cursor', 'merge-state');

    final builder = BoardBuilder<NumberTile>(_topology).cells(cells);
    for (final item in rawTiles) {
      if (item is! Map<String, Object?>) {
        throw InvalidValueError('tile entry must be an object', 'merge-state');
      }
      final at = _decodeCoord(item['at'], 'merge-state');
      final value = _requireInt(item['value'], 'tile.value', 'merge-state');
      builder.withCell(at, NumberTile(value));
    }

    final board = builder.build();
    final source = SeededPieceSource<TileSpawn>(
      _random.atState(cursor),
      TileSpawnRecipe(_fourPerHundred),
    );
    return MergeState(
      board,
      score,
      source,
      NumberTile(targetValue),
      targetReached,
      const {},
    );
  }

  static List<int> _encodeCoord(Coordinate c) => [
    for (var i = 0; i < c.dimension; i++) c.component(i),
  ];

  static Map<String, Object?> _decodeObject(String payload, String check) {
    final Object? decoded;
    try {
      decoded = jsonDecode(payload);
    } on FormatException catch (e) {
      throw InvalidValueError('invalid JSON payload: ${e.message}', check);
    }
    if (decoded is! Map<String, Object?>) {
      throw InvalidValueError('payload must be a JSON object', check);
    }
    return decoded;
  }

  static List<Coordinate> _decodeCoords(Object? raw, String check) {
    if (raw is! List<Object?>) {
      throw InvalidValueError('cells must be a JSON list', check);
    }
    return [for (final item in raw) _decodeCoord(item, check)];
  }

  static Coordinate _decodeCoord(Object? raw, String check) {
    if (raw is! List<Object?> || raw.isEmpty) {
      throw InvalidValueError('coordinate must be a non-empty list', check);
    }
    final components = <int>[];
    for (final v in raw) {
      if (v is! int) {
        throw InvalidValueError('coordinate component must be an int', check);
      }
      components.add(v);
    }
    return Coordinate(components);
  }

  static int _requireInt(Object? raw, String field, String check) {
    if (raw is! int) {
      throw InvalidValueError('$field must be an int', check);
    }
    return raw;
  }
}
