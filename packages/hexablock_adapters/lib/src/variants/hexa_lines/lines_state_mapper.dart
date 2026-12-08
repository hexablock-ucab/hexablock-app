import 'dart:convert';

import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// Encodes and decodes [LinesState] as JSON for saved games (FR-16, NFR-05).
class LinesStateMapper implements IStateCodec<LinesState> {
  /// Creates the codec over [topology], [random] and [catalog].
  LinesStateMapper(
    ITopology topology,
    IRandomSource random,
    List<LinesPiece> catalog,
  ) : _topology = topology,
      _random = random,
      _catalog = List.unmodifiable(catalog);

  final ITopology _topology;
  final IRandomSource _random;
  final List<LinesPiece> _catalog;

  @override
  String encode(LinesState state) {
    final offered = state.offered;
    return jsonEncode({
      'cells': [for (final c in state.board.coordinates) _encodeCoord(c)],
      'occupied': [
        for (final entry in state.board.occupied.entries)
          {'at': _encodeCoord(entry.key), 'color': entry.value.name},
      ],
      'tray': [
        for (var slot = 0; slot < 3; slot++)
          offered.containsKey(slot)
              ? {
                  'color': offered[slot]!.color.name,
                  'cells': [
                    for (final c in offered[slot]!.cells) _encodeCoord(c),
                  ],
                }
              : null,
      ],
      'score': state.score,
      'streak': state.streak,
      'cursor': state.sourceCursor,
      'cellsPlacedLastMove': state.cellsPlacedLastMove,
      'linesClearedLastMove': state.linesClearedLastMove,
    });
  }

  @override
  LinesState decode(String payload) {
    final map = _decodeObject(payload);
    final cells = _decodeCoords(map['cells']);
    final rawOccupied = map['occupied'];
    if (rawOccupied is! List<Object?>) {
      throw InvalidValueError('occupied must be a JSON list', 'lines-state');
    }
    final rawTray = map['tray'];
    if (rawTray is! List<Object?> || rawTray.length != 3) {
      throw InvalidValueError('tray must have 3 slots', 'lines-state');
    }

    final builder = BoardBuilder<TileColor>(_topology).cells(cells);
    for (final item in rawOccupied) {
      if (item is! Map<String, Object?>) {
        throw InvalidValueError(
          'occupied entry must be an object',
          'lines-state',
        );
      }
      final at = _decodeCoord(item['at']);
      final color = _decodeColor(item['color']);
      builder.withCell(at, color);
    }

    final slots = <LinesPiece?>[];
    for (final entry in rawTray) {
      if (entry == null) {
        slots.add(null);
        continue;
      }
      if (entry is! Map<String, Object?>) {
        throw InvalidValueError('tray slot must be an object', 'lines-state');
      }
      final color = _decodeColor(entry['color']);
      final pieceCells = _decodeCoords(entry['cells']);
      slots.add(LinesPiece(Shape(pieceCells.toSet(), _topology), color));
    }

    final score = _requireInt(map['score'], 'score');
    final streak = _requireInt(map['streak'], 'streak');
    final cursor = _requireInt(map['cursor'], 'cursor');
    final placed = _requireInt(
      map['cellsPlacedLastMove'],
      'cellsPlacedLastMove',
    );
    final cleared = _requireInt(
      map['linesClearedLastMove'],
      'linesClearedLastMove',
    );

    final source = SeededPieceSource<LinesPiece>(
      _random.atState(cursor),
      CatalogRecipe(_catalog),
    );
    return LinesState(
      builder.build(),
      Tray(slots),
      score,
      streak,
      source,
      placed,
      cleared,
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
        'lines-state',
      );
    }
    if (decoded is! Map<String, Object?>) {
      throw InvalidValueError('payload must be a JSON object', 'lines-state');
    }
    return decoded;
  }

  static List<Coordinate> _decodeCoords(Object? raw) {
    if (raw is! List<Object?>) {
      throw InvalidValueError('cells must be a JSON list', 'lines-state');
    }
    return [for (final item in raw) _decodeCoord(item)];
  }

  static Coordinate _decodeCoord(Object? raw) {
    if (raw is! List<Object?> || raw.isEmpty) {
      throw InvalidValueError(
        'coordinate must be a non-empty list',
        'lines-state',
      );
    }
    final components = <int>[];
    for (final v in raw) {
      if (v is! int) {
        throw InvalidValueError(
          'coordinate component must be an int',
          'lines-state',
        );
      }
      components.add(v);
    }
    return Coordinate(components);
  }

  static TileColor _decodeColor(Object? raw) {
    if (raw is! String) {
      throw InvalidValueError('color must be a string', 'lines-state');
    }
    for (final color in TileColor.values) {
      if (color.name == raw) {
        return color;
      }
    }
    throw InvalidValueError('unknown tile color "$raw"', 'lines-state');
  }

  static int _requireInt(Object? raw, String field) {
    if (raw is! int) {
      throw InvalidValueError('$field must be an int', 'lines-state');
    }
    return raw;
  }
}
