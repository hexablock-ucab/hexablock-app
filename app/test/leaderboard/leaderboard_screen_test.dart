import 'package:flutter_test/flutter_test.dart';

import '../support/app_test_api.dart';

// The ranking with its podium, table and level picker (spec 6.7; FR-13,
// FR-22).
void main() {
  testWidgets('should_put_the_first_three_on_the_podium_when_it_loads', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenARankingOf(players: 5);
    await app.whenThePlayerStartsTheApp();

    await app.whenThePlayerOpensTheLeaderboard();
    app.thenThePodiumShows(['player1', 'player2', 'player3']);
    await app.whenThePlayerScrollsToRank(4);

    app
      ..thenTheTableStartsAt(4)
      ..thenNothingOverflows();
  });

  testWidgets('should_leave_places_empty_when_there_are_few_players', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenARankingOf(players: 1);
    await app.whenThePlayerStartsTheApp();

    await app.whenThePlayerOpensTheLeaderboard();

    app
      ..thenThePodiumShows(['player1'])
      ..thenThereIsNoTable();
  });

  testWidgets('should_offer_more_when_a_full_page_arrives', (tester) async {
    final app = AppTestApi(tester).givenARankingOf(players: 50);
    await app.whenThePlayerStartsTheApp();

    await app.whenThePlayerOpensTheLeaderboard();

    await app.thenMorePlayersAreOffered();
  });

  testWidgets('should_load_the_ranking_when_the_player_retries', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenARankingOf(players: 3, failures: 1);
    await app.whenThePlayerStartsTheApp();
    await app.whenThePlayerOpensTheLeaderboard();

    await app.whenThePlayerRetriesTheLeaderboard();

    app.thenThePodiumShows(['player1', 'player2', 'player3']);
  });

  testWidgets('should_show_that_level_when_the_player_picks_it_on_the_board', (
    tester,
  ) async {
    final app = AppTestApi(tester).givenARankingOf(players: 3);
    await app.whenThePlayerStartsTheApp();
    await app.whenThePlayerOpensTheLeaderboard();
    await app.whenThePlayerPicksLeaderboardGame('hexa-fit');

    await app.whenThePlayerPicksTheRankingLevel(2);

    app.thenTheRankingLevelIs(2);
  });
}
