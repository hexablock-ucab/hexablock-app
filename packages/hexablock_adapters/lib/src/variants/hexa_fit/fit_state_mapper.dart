import 'dart:convert';

import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// A decoded Hexa Fit session: state, elapsed time, and undo/redo stacks
/// (FR-16, FR-45, FIT-5).
typedef DecodedFitSession = ({
  FitState state,
  Duration elapsed,
  List<FitSnapshot> past,
  List<FitSnapshot> future,
});

/// Encodes and decodes [FitState] (with elapsed time and undo/redo history) as
/// JSON for saved games (FR-16, FR-45, FIT-5, C-22, NFR-05).
class FitStateMapper implements IStateCodec<FitState> {
  /// Creates the codec over [topology].
  const FitStateMapper(ITopology topology) : _topology = topology;

  final ITopology _topology;

  @override
  String encode(FitState state) => encodeSession(state);

  /// Encodes [state] together with the [elapsed] time and the undo/redo [past]
  /// and [future] snapshots.
  String encodeSession(
    FitState state, {
    Duration elapsed = Duration.zero,
    List<FitSnapshot> past = const [],
    List<FitSnapshot> future = const [],
  }) => jsonEncode({
    'cells': [for (final c in state.board.coordinates) _encodeCoord(c)],
    'moves': state.moves,
    'elapsedMicroseconds': elapsed.inMicroseconds,
    'pieces': _encodePieces(state.pieces),
    'placements': _encodePlacements(state.placements),
    // Only the originator reads a memento (GoF), so each snapshot is saved as
    // the state it restores.
    'past': [for (final snap in past) _encodeLayout(state.restoredFrom(snap))],
    'future': [
      for (final snap in future) _encodeLayout(state.restoredFrom(snap)),
    ],
  });

  @override
  FitState decode(String payload) => decodeSession(payload).state;

  /// Decodes [payload] into the state, elapsed time, and undo/redo stacks.
  DecodedFitSession decodeSession(String payload) {
    final map = _decodeObject(payload);
    final figureCells = _decodeCoords(map['cells']);
    final moves = _requireNonNegativeInt(map['moves'], 'moves');
    final elapsed = Duration(
      microseconds: _requireNonNegativeInt(
        map['elapsedMicroseconds'],
        'elapsedMicroseconds',
      ),
    );
    final pieces = _decodePieces(map['pieces']);
    final placements = _decodePlacements(map['placements']);
    final board = _buildBoard(figureCells, pieces, placements);
    final state = FitState.restore(board, pieces, placements, moves);

    final past = _decodeSnapshots(map['past'], figureCells);
    final future = _decodeSnapshots(map['future'], figureCells);
    return (state: state, elapsed: elapsed, past: past, future: future);
  }

  Board<int> _buildBoard(
    List<Coordinate> figureCells,
    List<FitPiece> pieces,
    Map<int, Coordinate> placements,
  ) {
    final byId = {for (final piece in pieces) piece.id: piece};
    final builder = BoardBuilder<int>(_topology).cells(figureCells);
    for (final entry in placements.entries) {
      final piece = byId[entry.key];
      if (piece == null) {
        throw InvalidValueError(
          'placed piece ${entry.key} is missing from pieces',
          'fit-state',
        );
      }
      for (final cell in piece.cellsAt(entry.value)) {
        builder.withCell(cell, entry.key);
      }
    }
    return builder.build();
  }

  static List<Map<String, Object?>> _encodePieces(List<FitPiece> pieces) => [
    for (final piece in pieces)
      {
        'id': piece.id,
        'cells': [for (final c in piece.cells) _encodeCoord(c)],
      },
  ];

  static List<Map<String, Object?>> _encodePlacements(
    Map<int, Coordinate> placements,
  ) => [
    for (final entry in placements.entries)
      {'id': entry.key, 'at': _encodeCoord(entry.value)},
  ];

  static Map<String, Object?> _encodeLayout(FitState state) => {
    'pieces': _encodePieces(state.pieces),
    'placements': _encodePlacements(state.placements),
  };

  List<FitPiece> _decodePieces(Object? raw) {
    if (raw is! List<Object?>) {
      throw InvalidValueError('pieces must be a JSON list', 'fit-state');
    }
    final pieces = <FitPiece>[];
    for (final entry in raw) {
      if (entry is! Map<String, Object?>) {
        throw InvalidValueError('piece must be an object', 'fit-state');
      }
      final id = _requireInt(entry['id'], 'piece.id');
      final cells = _decodeCoords(entry['cells']);
      pieces.add(FitPiece(id, Shape(cells.toSet(), _topology)));
    }
    return pieces;
  }

  Map<int, Coordinate> _decodePlacements(Object? raw) {
    if (raw is! List<Object?>) {
      throw InvalidValueError('placements must be a JSON list', 'fit-state');
    }
    final placements = <int, Coordinate>{};
    for (final entry in raw) {
      if (entry is! Map<String, Object?>) {
        throw InvalidValueError('placement must be an object', 'fit-state');
      }
      final id = _requireInt(entry['id'], 'placement.id');
      placements[id] = _decodeCoord(entry['at']);
    }
    return placements;
  }

  List<FitSnapshot> _decodeSnapshots(
    Object? raw,
    List<Coordinate> figureCells,
  ) {
    if (raw == null) {
      return const [];
    }
    if (raw is! List<Object?>) {
      throw InvalidValueError('snapshots must be a JSON list', 'fit-state');
    }
    final result = <FitSnapshot>[];
    for (final entry in raw) {
      if (entry is! Map<String, Object?>) {
        throw InvalidValueError('snapshot must be an object', 'fit-state');
      }
      final pieces = _decodePieces(entry['pieces']);
      final placements = _decodePlacements(entry['placements']);
      final board = _buildBoard(figureCells, pieces, placements);
      result.add(FitState.restore(board, pieces, placements, 0).toSnapshot());
    }
    return List.unmodifiable(result);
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

  static int _requireNonNegativeInt(Object? raw, String field) {
    final value = _requireInt(raw, field);
    if (value < 0) {
      throw InvalidValueError('$field must be non-negative', 'fit-state');
    }
    return value;
  }
}
