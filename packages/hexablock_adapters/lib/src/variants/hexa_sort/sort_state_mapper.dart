import 'dart:convert';

import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// Encodes and decodes [SortState] as JSON (C-22, NFR-05).
class SortStateMapper implements IStateCodec<SortState> {
  /// Creates the codec over [topology].
  const SortStateMapper(ITopology topology) : _topology = topology;

  final ITopology _topology;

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
    'offered': [for (final color in state.offered.tiles) color.name],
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
    final offered = ColorStack(_decodeColors(map['offered']));
    final goals = _requireNonNegativeInt(map['goals'], 'goals');
    final moves = _requireNonNegativeInt(map['moves'], 'moves');
    final score = _requireNonNegativeInt(map['score'], 'score');

    final emptyBoard = BoardBuilder<ColorStack>(_topology).cells(cells).build();
    final targetBuilder = BoardBuilder<ColorStack>(_topology).cells(cells);
    for (final entry in rawStacks) {
      if (entry is! Map<String, Object?>) {
        throw InvalidValueError('stack entry must be an object', 'sort-state');
      }
      final at = _decodeCoord(entry['at']);
      final tiles = _decodeColors(entry['tiles']);
      targetBuilder.withCell(at, ColorStack(tiles));
    }
    final targetBoard = targetBuilder.build();

    final source = _RepeatingStackSource(offered);
    final anchor = emptyBoard.coordinates.first;
    var state = SortState.start(emptyBoard, source);
    for (var i = 0; i < moves; i++) {
      state = state.withStackPlaced(anchor).withCascade(emptyBoard, const []);
    }
    final removed = [
      for (var i = 0; i < goals; i++) TopBlock(TileColor.red, 1),
    ];
    state = state.withCascade(targetBoard, removed);
    if (score > 0) {
      state = state.withPointsAdded(score);
    }
    return state;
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

  static int _requireNonNegativeInt(Object? raw, String field) {
    if (raw is! int || raw < 0) {
      throw InvalidValueError(
        '$field must be a non-negative int',
        'sort-state',
      );
    }
    return raw;
  }
}

class _RepeatingStackSource implements IPieceSource<ColorStack> {
  const _RepeatingStackSource(this._stack, [this._cursor = 0]);

  final ColorStack _stack;
  final int _cursor;

  @override
  bool get isExhausted => false;

  @override
  int get cursor => _cursor;

  @override
  PieceDraw<ColorStack> next() =>
      (piece: _stack, rest: _RepeatingStackSource(_stack, _cursor + 1));

  @override
  IPieceSource<ColorStack> restoredAt(int cursor) =>
      _RepeatingStackSource(_stack, cursor);
}
