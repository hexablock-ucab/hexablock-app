import 'dart:convert';

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/level_file_mother.dart';
import '../support/random_mother.dart';

void main() {
  test('should_build_every_bundled_hexa_fit_level_when_the_files_are_read', () {
    final files = LevelFileMother.bundled('hexa-fit');
    final mapper = LevelFileMother.fitMapper();

    final levels = [
      for (final document in files.values) mapper.toLevel(document),
    ];

    expect(levels, hasLength(15));
    expect(levels.toSet(), hasLength(15));
    expect([
      for (final d in files.values) const LevelMapper().parse(d).number,
    ], List.generate(15, (i) => i + 1));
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
      expect(levels.toSet(), hasLength(10));
      expect([
        for (final d in files.values) const LevelMapper().parse(d).number,
      ], List.generate(10, (i) => i + 1));
    },
  );

  test(
    'should_draw_the_shared_test_vector_when_the_first_sort_level_is_played',
    () {
      // The API schema example is the first level with seed 1001; the
      // bundled level took another seed with the tray of three (task 0031).
      final document =
          LevelFileMother.bundled('hexa-sort')['hexa-sort-001.json']!
              .replaceFirst(RegExp(r'"seed": \d+'), '"seed": 1001');
      final level = LevelFileMother.sortMapper().toLevel(document);

      var tray = level.trayFrom(RandomMother.seeded());
      final stacks = <List<TileColor>>[];
      for (var i = 0; i < 3; i++) {
        final draw = tray.next();
        stacks.add(draw.piece.tiles);
        tray = draw.rest;
      }

      expect(stacks, [
        [TileColor.red],
        [TileColor.cyan, TileColor.red, TileColor.red],
        [TileColor.cyan, TileColor.red],
      ]);
      expect(tray.cursor, 3599191430);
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
      final figure = level.emptyBoard().coordinates.toSet();
      final covered = <Coordinate>[];
      var source = level.pieceSource();
      for (final placement in solution) {
        if (source.isExhausted) {
          covered.clear();
          break;
        }
        final draw = source.next();
        source = draw.rest;
        final at = Coordinate((placement['at']! as List<Object?>).cast<int>());
        covered.addAll(
          draw.piece.rotated(placement['rotation']! as int).cellsAt(at),
        );
      }
      final exact =
          source.isExhausted &&
          covered.length == covered.toSet().length &&
          covered.toSet().containsAll(figure) &&
          figure.containsAll(covered);
      if (!exact) {
        failures.add(name);
      }
    }

    expect(failures, isEmpty);
  });
}
