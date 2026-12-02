import 'dart:convert';

import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/level_file_mother.dart';

void main() {
  test('should_build_every_bundled_hexa_fit_level_when_the_files_are_read', () {
    final files = LevelFileMother.bundled('hexa-fit');
    final mapper = LevelFileMother.fitMapper();

    final levels = [
      for (final document in files.values) mapper.toLevel(document),
    ];

    expect(levels, hasLength(15));
    expect(levels.map((l) => l.header.number), List.generate(15, (i) => i + 1));
    expect(levels.map((l) => '${l.header.id}.json'), files.keys);
  });

  test(
    'should_build_every_bundled_hexa_sort_level_when_the_files_are_read',
    () {
      final files = LevelFileMother.bundled('hexa-sort');
      final mapper = LevelFileMother.sortMapper();

      final levels = [
        for (final document in files.values) mapper.toLevel(document),
      ];

      expect(levels, hasLength(10));
      expect(
        levels.map((l) => l.header.number),
        List.generate(10, (i) => i + 1),
      );
      expect(levels.map((l) => l.seed).toSet(), hasLength(10));
    },
  );

  test('should_cover_the_figure_exactly_when_each_piece_follows_the_solution_of_its_level', () {
    final files = LevelFileMother.bundled('hexa-fit');
    final mapper = LevelFileMother.fitMapper();

    final failures = <String>[];
    for (final MapEntry(key: name, value: document) in files.entries) {
      final level = mapper.toLevel(document);
      final payload =
          (jsonDecode(document) as Map<String, Object?>)['payload']!
              as Map<String, Object?>;
      final solution = (payload['solution']! as List<Object?>)
          .cast<Map<String, Object?>>();
      final covered = <Coordinate>[];
      for (final (i, placement) in solution.indexed) {
        final at = Coordinate((placement['at']! as List<Object?>).cast<int>());
        covered.addAll(
          level.pieces[i].shape
              .rotated(placement['rotation']! as int)
              .placedAt(at),
        );
      }
      final exact =
          solution.length == level.pieces.length &&
          covered.length == covered.toSet().length &&
          covered.toSet().containsAll(level.figure) &&
          level.figure.containsAll(covered);
      if (!exact) {
        failures.add(name);
      }
    }

    expect(failures, isEmpty);
  });
}
