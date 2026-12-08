import 'package:test/test.dart';

import '../support/game_view_model_test_api.dart';

void main() {
  late GameViewModelTestApi api;

  setUp(() => api = GameViewModelTestApi());
  tearDown(() => api.dispose());

  test(
    'should_play_the_last_level_played_when_the_player_continues_a_level_game',
    () async {
      await api.givenPlayedAndLeft('hexa-fit', levelId: 'hexa-fit-001');

      await api.whenThePlayerContinues('hexa-fit');

      api.thenPlaying('hexa-fit', levelId: 'hexa-fit-001');
    },
  );

  test(
    'should_play_the_continued_game_when_another_game_was_played_last',
    () async {
      await api.givenPlayedAndLeft('hexa-fit', levelId: 'hexa-fit-001');
      await api.givenPlayedAndLeft('hexa-merge');

      await api.whenThePlayerContinues('hexa-fit');

      api.thenPlaying('hexa-fit', levelId: 'hexa-fit-001');
    },
  );
  test(
    'should_show_the_notice_of_the_variant_with_its_values_when_one_arrives',
    () {
      api.whenTheSessionSends((key: 'mergeReachedTitle', args: {'target': 64}));

      api.thenTheNoticeIs('mergeReachedTitle', {'target': 64});
    },
  );

  test('should_show_the_rejection_first_when_a_move_is_refused', () {
    api.whenTheSessionSends((
      key: 'mergeReachedTitle',
      args: {'target': 64},
    ), rejection: 'rejectOccupied');

    api.thenTheNoticeIs('rejectOccupied', const {});
  });
}
