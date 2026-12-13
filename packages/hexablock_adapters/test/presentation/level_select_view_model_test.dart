import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

import '../support/level_select_test_api.dart';

// Level selection before playing (FR-02, FR-04, FR-08, FR-16, LEVEL-1).
void main() {
  test('should_select_the_saved_level_when_a_level_has_a_saved_game', () async {
    final api = LevelSelectTestApi()
      ..givenLevels(completed: 3, unlocked: 4, saved: 2);

    await api.whenTheLevelsAreLoaded();

    api.thenTheSelectedLevelIs(2);
  });

  test(
    'should_select_the_first_uncompleted_level_when_nothing_is_saved',
    () async {
      final api = LevelSelectTestApi()..givenLevels(completed: 3, unlocked: 4);

      await api.whenTheLevelsAreLoaded();

      api.thenTheSelectedLevelIs(4);
    },
  );

  test('should_select_the_last_level_when_every_level_is_completed', () async {
    final api = LevelSelectTestApi()..givenLevels(completed: 5, unlocked: 5);

    await api.whenTheLevelsAreLoaded();

    api.thenTheSelectedLevelIs(5);
  });

  test('should_keep_the_selection_when_the_player_taps_a_level', () async {
    final api = LevelSelectTestApi()..givenLevels(completed: 3, unlocked: 4);
    await api.whenTheLevelsAreLoaded();

    api.whenThePlayerSelects(1);

    api.thenTheSelectedLevelIs(1);
  });

  test('should_add_up_completed_levels_and_stars_when_loaded', () async {
    final api = LevelSelectTestApi()..givenLevels(completed: 3, unlocked: 4);

    await api.whenTheLevelsAreLoaded();

    api.thenTheTotalsAre(completed: 3, stars: 6);
  });
}
