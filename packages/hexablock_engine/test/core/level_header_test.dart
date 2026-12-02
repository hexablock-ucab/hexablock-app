import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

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

  test('should_be_newer_when_the_same_level_has_a_higher_version', () {
    final stored = LevelMother.header(version: 1);
    final downloaded = LevelMother.header(version: 2);

    final newer = downloaded.isNewerThan(stored);

    expect(newer, isTrue);
    expect(stored.isNewerThan(downloaded), isFalse);
  });

  test('should_refuse_the_header_when_the_game_id_version_or_difficulty_is_out_of_range', () {
    final attempts = <void Function()>[
      () => LevelMother.header(gameId: 'Hexa Fit', id: 'Hexa Fit-001'),
      () => LevelMother.header(version: 0),
      () => LevelMother.header(difficulty: 6),
      () => LevelMother.header(number: 0, id: 'hexa-fit-000'),
    ];

    final refused = attempts.where((attempt) {
      try {
        attempt();
        return false;
      } on InvalidValueError {
        return true;
      }
    });

    expect(refused, hasLength(attempts.length));
  });
}
