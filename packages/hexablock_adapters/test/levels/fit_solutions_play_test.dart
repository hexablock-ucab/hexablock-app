import 'dart:convert';

import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/level_file_mother.dart';

class _StillClock implements IClock {
  @override
  DateTime get now => DateTime.utc(2026, 12, 3);
}

void main() {
  test('should_win_every_bundled_fit_level_when_its_solution_is_played', () {
    final mapper = LevelFileMother.fitMapper();
    final unsolved = <String>[];

    for (final MapEntry(key: name, value: document) in LevelFileMother.bundled(
      'hexa-fit',
    ).entries) {
      final engine = const GameAssembler()
          .newGame(HexaFitFactory(mapper.toLevel(document), _StillClock()))
          .engine;
      final payload =
          (jsonDecode(document) as Map<String, Object?>)['payload']!
              as Map<String, Object?>;
      final solution = (payload['solution']! as List<Object?>)
          .cast<Map<String, Object?>>();
      for (final (piece, placement) in solution.indexed) {
        final steps = placement['rotation']! as int;
        if (steps > 0) {
          engine.submit(RotateFitPiece(piece, steps));
        }
        final at = Coordinate((placement['at']! as List<Object?>).cast<int>());
        engine.submit(PlaceFitPiece(piece, at));
      }
      if (engine.phase != PhaseKind.won) {
        unsolved.add(name);
      }
    }

    expect(unsolved, isEmpty);
  });
}
