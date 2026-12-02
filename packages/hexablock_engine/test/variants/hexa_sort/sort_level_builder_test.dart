import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/level_mother.dart';

void main() {
  test('should_build_the_level_when_every_check_of_the_format_passes', () {
    final level = LevelMother.sortLevel();

    expect(level.colors, [TileColor.red, TileColor.cyan, TileColor.green]);
    expect([level.firstThreshold, level.secondThreshold], [16, 11]);
    expect(level.header.gameId, 'hexa-sort');
  });

  test('should_refuse_the_level_with_check_s1_when_the_smallest_stack_is_above_the_largest', () {
    void attempt() => LevelMother.sortLevel(minStackSize: 5, maxStackSize: 3);

    expect(attempt, throwsCheck('S1'));
  });

  test('should_refuse_the_level_with_check_s2_when_the_first_threshold_is_not_above_the_second', () {
    void attempt() =>
        LevelMother.sortLevel(firstThreshold: 20, secondThreshold: 30);

    expect(attempt, throwsCheck('S2'));
  });

  test('should_refuse_the_level_with_check_board_topology_when_the_topology_is_not_registered', () {
    void attempt() => LevelMother.sortLevel(topology: 'square');

    expect(attempt, throwsCheck('board.topology'));
  });

  test('should_refuse_the_level_when_a_color_repeats', () {
    void attempt() =>
        LevelMother.sortLevel(colors: [TileColor.red, TileColor.red]);

    expect(attempt, throwsA(isA<InvalidValueError>()));
  });
}
