import 'package:test/test.dart';

import '../support/list_games_test_api.dart';

void main() {
  test('should_list_one_game_per_module_in_registration_order_when_the_home_screen_opens', () async {
    final catalog = ListGamesTestApi().givenRegisteredGames([
      'game-b',
      'game-a',
    ]);

    await catalog.whenTheHomeScreenListsTheGames();

    catalog.thenTheGamesAre(['game-b', 'game-a']);
  });

  test('should_refuse_a_module_when_its_game_is_already_registered', () {
    final catalog = ListGamesTestApi().givenRegisteredGames(['game-a']);

    void attempt() => catalog.whenTheSameGameIsRegisteredAgain('game-a');

    expect(attempt, throwsArgumentError);
  });
}
