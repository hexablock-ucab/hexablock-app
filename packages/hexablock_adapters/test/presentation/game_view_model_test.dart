import 'package:hexablock_application/hexablock_application.dart';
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
    'should_send_the_progress_when_a_new_game_discards_the_saved_one',
    () async {
      await api.givenAMergeGameLeftHalfway();

      await api.whenThePlayerStarts('hexa-merge');

      api.thenTheProgressWasSent(1);
    },
  );

  test('should_send_nothing_when_a_new_game_replaces_none', () async {
    await api.whenThePlayerStarts('hexa-merge');

    api.thenTheProgressWasSent(0);
  });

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

  test('should_answer_false_when_queried_whether_a_piece_fits_before_a_game_starts', () {
    final fits = api.whenCheckingPieceFitsAt(0, const [0, 0]);

    expect(fits, isFalse);
  });

  test(
    'should_answer_whether_a_piece_fits_the_board_cell_when_fit_is_playing',
    () async {
      await api.givenStarted('hexa-fit', levelId: 'hexa-fit-001');

      final fits = api.whenCheckingPieceFitsAt(0, const [0, -1]);

      expect(fits, isTrue);
    },
  );

  test('should_answer_whether_a_swipe_moves_when_merge_is_playing', () async {
    await api.givenStarted('hexa-merge');

    final moves = [for (var i = 0; i < 6; i++) api.whenCheckingSwipeMoves(i)];

    expect(moves, contains(true));
  });

  test(
    'should_answer_whether_a_placed_piece_can_be_lifted_when_fit_is_playing',
    () async {
      await api.givenStarted('hexa-fit', levelId: 'hexa-fit-001');
      await api.givenApplied(PlayerIntent.drop(0, const [0, -1]));

      final liftable = api.whenCheckingCanLiftAt(const [0, -1]);

      expect(liftable, isTrue);
    },
  );
}
