import 'dart:convert';

import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// Encodes and decodes [SortState] (including its tray of three stacks and
/// its seeded generator cursor) as JSON for saved games (FR-16, C-22,
/// NFR-05).
///
/// A game saved before the tray offered three stacks has `offered` and no
/// `tray`; [decode] refuses it with check `sort-state`, so the use case
/// discards it and starts a new game.
class SortStateMapper implements IStateCodec<SortState> {
  /// Creates the codec over [topology] and the level's tray [source].
  const SortStateMapper(ITopology topology, IPieceSource<ColorStack> source)
    : _topology = topology,
      _source = source;

  final ITopology _topology;
  final IPieceSource<ColorStack> _source;

  @override
  String encode(SortState state) => jsonEncode({
    'cells': [for (final c in state.board.coordinates) _encodeCoord(c)],
    'stacks': [
      for (final entry in state.board.occupied.entries)
        {
          'at': _encodeCoord(entry.key),
          'tiles': [for (final color in entry.value.tiles) color.name],
        },
    ],
    'tray': [
      for (var slot = 0; slot < state.tray.capacity; slot++)
        state.tray.hasPieceAt(slot)
            ? [for (final color in state.tray.pieceAt(slot).tiles) color.name]
            : null,
    ],
    'cursor': state.sourceCursor,
    'goals': state.goals,
    'moves': state.moves,
    'score': state.score,
  });

  @override
  SortState decode(String payload) {
    final map = _decodeObject(payload);
    final cells = _decodeCoords(map['cells']);
    final rawStacks = map['stacks'];
    if (rawStacks is! List<Object?>) {
      throw InvalidValueError('stacks must be a JSON list', 'sort-state');
    }
    final rawTray = map['tray'];
    if (rawTray is! List<Object?>) {
      throw InvalidValueError('tray must be a JSON list', 'sort-state');
    }
    final tray = Tray<ColorStack>([
      for (final slot in rawTray)
        slot == null ? null : ColorStack(_decodeColors(slot)),
    ]);
    final cursor = _requireInt(map['cursor'], 'cursor');
    final goals = _requireNonNegativeInt(map['goals'], 'goals');
    final moves = _requireNonNegativeInt(map['moves'], 'moves');
    final score = _requireNonNegativeInt(map['score'], 'score');

    final builder = BoardBuilder<ColorStack>(_topology).cells(cells);
    for (final entry in rawStacks) {
      if (entry is! Map<String, Object?>) {
        throw InvalidValueError('stack entry must be an object', 'sort-state');
      }
      final at = _decodeCoord(entry['at']);
      final tiles = _decodeColors(entry['tiles']);
      builder.withCell(at, ColorStack(tiles));
    }

    return SortState.restore(
      builder.build(),
      tray,
      _source.restoredAt(cursor),
      goals,
      moves,
      score,
    );
  }

  static List<int> _encodeCoord(Coordinate c) => [
    for (var i = 0; i < c.dimension; i++) c.component(i),
  ];

  static Map<String, Object?> _decodeObject(String payload) {
    final Object? decoded;
    try {
      decoded = jsonDecode(payload);
    } on FormatException catch (e) {
      throw InvalidValueError(
        'invalid JSON payload: ${e.message}',
        'sort-state',
      );
    }
    if (decoded is! Map<String, Object?>) {
      throw InvalidValueError('payload must be a JSON object', 'sort-state');
    }
    return decoded;
  }

  static List<Coordinate> _decodeCoords(Object? raw) {
    if (raw is! List<Object?>) {
      throw InvalidValueError('cells must be a JSON list', 'sort-state');
    }
    return [for (final item in raw) _decodeCoord(item)];
  }

  static Coordinate _decodeCoord(Object? raw) {
    if (raw is! List<Object?> || raw.isEmpty) {
      throw InvalidValueError(
        'coordinate must be a non-empty list',
        'sort-state',
      );
    }
    final components = <int>[];
    for (final v in raw) {
      if (v is! int) {
        throw InvalidValueError(
          'coordinate component must be an int',
          'sort-state',
        );
      }
      components.add(v);
    }
    return Coordinate(components);
  }

  static List<TileColor> _decodeColors(Object? raw) {
    if (raw is! List<Object?>) {
      throw InvalidValueError('tiles must be a JSON list', 'sort-state');
    }
    return [for (final item in raw) _decodeColor(item)];
  }

  static TileColor _decodeColor(Object? raw) {
    if (raw is! String) {
      throw InvalidValueError('color must be a string', 'sort-state');
    }
    for (final color in TileColor.values) {
      if (color.name == raw) {
        return color;
      }
    }
    throw InvalidValueError('unknown tile color "$raw"', 'sort-state');
  }

  static int _requireInt(Object? raw, String field) {
    if (raw is! int) {
      throw InvalidValueError('$field must be an int', 'sort-state');
    }
    return raw;
  }

  static int _requireNonNegativeInt(Object? raw, String field) {
    final value = _requireInt(raw, field);
    if (value < 0) {
      throw InvalidValueError(
        '$field must be a non-negative int',
        'sort-state',
      );
    }
    return value;
  }
}
