import 'package:test/test.dart';

import '../support/game_engine_test_api.dart';

const _moves = [
  [0, 0],
  [1, -1],
  [0, -1],
  [-1, 0],
  [2, -2],
  [1, 0],
  [-2, 1],
  [0, 1],
  [-1, 1],
  [2, -1],
];

void main() {
  group('replay (S10)', () {
    test('should_end_in_the_same_board_score_and_phase_when_the_same_seed_plays_the_same_moves', () {
      final first = GameEngineTestApi.newGame(
        radius: 2,
        seed: 2026,
      ).givenPlacedAt(_moves);
      final second = GameEngineTestApi.newGame(radius: 2, seed: 2026);

      second.whenPlayingMoves(_moves);

      expect(second.thenMoves, _moves.length);
      expect(second.thenBoard, first.thenBoard);
      expect(second.thenScore, first.thenScore);
      expect(second.thenPhase, first.thenPhase);
    });

    test('should_place_other_pieces_when_the_seed_differs', () {
      final first = GameEngineTestApi.newGame(
        radius: 2,
        seed: 1,
      ).givenPlacedAt(_moves.sublist(0, 6));
      final second = GameEngineTestApi.newGame(radius: 2, seed: 2);

      second.whenPlayingMoves(_moves.sublist(0, 6));

      expect(second.thenBoard, isNot(first.thenBoard));
    });
  });
}
