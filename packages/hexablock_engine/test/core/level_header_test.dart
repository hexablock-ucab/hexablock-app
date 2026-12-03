import 'package:test/test.dart';

import '../support/board_mother.dart';
import '../support/level_mother.dart';

void main() {
  test('should_refuse_the_level_with_check_l1_when_the_id_does_not_end_with_its_number', () {
    void attempt() => LevelMother.header(id: 'hexa-fit-002', number: 3);

    expect(attempt, throwsCheck('L1'));
  });

  test(
    'should_refuse_the_level_with_check_l1_when_the_id_names_another_game',
    () {
      void attempt() =>
          LevelMother.header(id: 'hexa-fit-001', gameId: 'hexa-sort');

      expect(attempt, throwsCheck('L1'));
    },
  );

  test('should_refuse_the_level_with_check_l1_when_the_number_is_below_1', () {
    void attempt() => LevelMother.header(number: 0, id: 'hexa-fit-000');

    expect(attempt, throwsCheck('L1'));
  });

  test('should_refuse_the_level_with_check_level_game_id_when_the_game_id_has_spaces', () {
    void attempt() =>
        LevelMother.header(gameId: 'Hexa Fit', id: 'Hexa Fit-001');

    expect(attempt, throwsCheck('level-game-id'));
  });

  test(
    'should_refuse_the_level_with_check_level_version_when_the_version_is_0',
    () {
      void attempt() => LevelMother.header(version: 0);

      expect(attempt, throwsCheck('level-version'));
    },
  );

  test('should_refuse_the_level_with_check_level_difficulty_when_the_difficulty_is_6', () {
    void attempt() => LevelMother.header(difficulty: 6);

    expect(attempt, throwsCheck('level-difficulty'));
  });

  test('should_be_newer_when_the_same_level_has_a_higher_version', () {
    final stored = LevelMother.header(version: 1);
    final downloaded = LevelMother.header(version: 2, difficulty: 3);

    final newer = downloaded.isNewerThan(stored);

    expect(newer, isTrue);
    expect(stored.isNewerThan(downloaded), isFalse);
    expect(downloaded.isNewerThan(LevelMother.header(number: 2)), isFalse);
    expect(
      [
        downloaded.id,
        downloaded.gameId,
        downloaded.number,
        downloaded.version,
        downloaded.difficulty,
      ],
      ['hexa-fit-001', 'hexa-fit', 1, 2, 3],
    );
  });
}
