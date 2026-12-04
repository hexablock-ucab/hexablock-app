import 'dart:convert';

import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// Encodes and decodes [FitState] as JSON (C-22, NFR-05).
class FitStateMapper implements IStateCodec<FitState> {
  /// Creates the codec over [topology].
  const FitStateMapper(ITopology topology) : _topology = topology;

  final ITopology _topology;

  @override
  String encode(FitState state) {
    final placedGroups = <int, List<Coordinate>>{};
    for (final entry in state.board.occupied.entries) {
      placedGroups.putIfAbsent(entry.value, () => []).add(entry.key);
    }
    final placed = <Map<String, Object?>>[];
    for (final entry in placedGroups.entries) {
      final covered = entry.value;
      final origin = covered.first;
      placed.add({
        'id': entry.key,
        'at': _encodeCoord(origin),
        'cells': [
          for (final cell in covered)
            [
              for (var i = 0; i < cell.dimension; i++)
                cell.component(i) - origin.component(i),
            ],
        ],
      });
    }
    return jsonEncode({
      'cells': [for (final c in state.board.coordinates) _encodeCoord(c)],
      'moves': state.moves,
      'freePieces': [
        for (final piece in state.freePieces)
          {
            'id': piece.id,
            'cells': [for (final c in piece.cells) _encodeCoord(c)],
          },
      ],
      'placedPieces': placed,
    });
  }

  @override
  FitState decode(String payload) {
    final map = _decodeObject(payload);
    final figureCells = _decodeCoords(map['cells']);
    final moves = _requireInt(map['moves'], 'moves');
    if (moves < 0) {
      throw InvalidValueError('moves $moves is below 0', 'fit-state');
    }
    final rawFree = map['freePieces'];
    final rawPlaced = map['placedPieces'];
    if (rawFree is! List<Object?> || rawPlaced is! List<Object?>) {
      throw InvalidValueError(
        'freePieces and placedPieces must be JSON lists',
        'fit-state',
      );
    }

    final allPieces = <FitPiece>[];
    for (final entry in rawFree) {
      if (entry is! Map<String, Object?>) {
        throw InvalidValueError('free piece must be an object', 'fit-state');
      }
      final id = _requireInt(entry['id'], 'piece.id');
      final cells = _decodeCoords(entry['cells']);
      allPieces.add(FitPiece(id, Shape(cells.toSet(), _topology)));
    }

    final boardBuilder = BoardBuilder<int>(_topology).cells(figureCells);
    final placements = <int, Coordinate>{};
    for (final entry in rawPlaced) {
      if (entry is! Map<String, Object?>) {
        throw InvalidValueError('placed piece must be an object', 'fit-state');
      }
      final id = _requireInt(entry['id'], 'piece.id');
      final at = _decodeCoord(entry['at']);
      final cells = _decodeCoords(entry['cells']);
      final piece = FitPiece(id, Shape(cells.toSet(), _topology));
      allPieces.add(piece);
      placements[id] = at;
      for (final cell in piece.cellsAt(at)) {
        boardBuilder.withCell(cell, id);
      }
    }
    if (allPieces.isEmpty) {
      throw InvalidValueError(
        'a Hexa Fit state needs at least one piece',
        'fit-state',
      );
    }
    allPieces.sort((a, b) => a.id.compareTo(b.id));

    final emptyBoard = BoardBuilder<int>(_topology).cells(figureCells).build();
    final targetBoard = boardBuilder.build();
    var state = FitState.start(emptyBoard, FixedPieceSource(allPieces));
    for (var i = 0; i < moves; i++) {
      state = state.withRotated(allPieces.first.id, 1);
    }
    return state.restoredFrom(FitSnapshot(targetBoard, placements, allPieces));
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
        'fit-state',
      );
    }
    if (decoded is! Map<String, Object?>) {
      throw InvalidValueError('payload must be a JSON object', 'fit-state');
    }
    return decoded;
  }

  static List<Coordinate> _decodeCoords(Object? raw) {
    if (raw is! List<Object?>) {
      throw InvalidValueError('cells must be a JSON list', 'fit-state');
    }
    return [for (final item in raw) _decodeCoord(item)];
  }

  static Coordinate _decodeCoord(Object? raw) {
    if (raw is! List<Object?> || raw.isEmpty) {
      throw InvalidValueError(
        'coordinate must be a non-empty list',
        'fit-state',
      );
    }
    final components = <int>[];
    for (final v in raw) {
      if (v is! int) {
        throw InvalidValueError(
          'coordinate component must be an int',
          'fit-state',
        );
      }
      components.add(v);
    }
    return Coordinate(components);
  }

  static int _requireInt(Object? raw, String field) {
    if (raw is! int) {
      throw InvalidValueError('$field must be an int', 'fit-state');
    }
    return raw;
  }
}
