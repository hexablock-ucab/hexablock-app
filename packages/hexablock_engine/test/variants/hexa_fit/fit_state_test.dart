import 'package:test/test.dart';

import '../../support/board_mother.dart';
import '../../support/fit_mother.dart';

void main() {
  group('FitState', () {
    test(
      'should_refuse_the_placement_when_the_piece_overlaps_a_placed_one',
      () {
        final state = FitMother.state(placed: {0: (0, 0)});

        void attempt() => state.withPlaced(1, FitMother.at(0, 0));

        expect(attempt, throwsCheck('hexa-fit-cannot-place'));
      },
    );

    test('should_refuse_the_placement_when_the_piece_is_already_placed', () {
      final state = FitMother.state(placed: {0: (1, 0)});

      void attempt() => state.withPlaced(0, FitMother.at(1, 0));

      expect(attempt, throwsCheck('hexa-fit-cannot-place'));
    });

    test('should_refuse_the_removal_when_the_piece_is_not_placed', () {
      final state = FitMother.state();

      void attempt() => state.withLifted(1);

      expect(attempt, throwsCheck('hexa-fit-not-placed'));
    });

    test('should_refuse_the_rotation_when_the_piece_is_on_the_board', () {
      final state = FitMother.state(placed: {0: (0, 0)});

      void attempt() => state.withRotated(0, 1);

      expect(attempt, throwsCheck('hexa-fit-rotate-off-board'));
    });

    test('should_refuse_the_rotation_when_it_has_fewer_than_one_step', () {
      final state = FitMother.state();

      void attempt() => state.withRotated(0, 0);

      expect(attempt, throwsCheck('rotation-steps'));
    });

    test('should_free_exactly_the_cells_of_the_piece_when_it_is_lifted', () {
      final state = FitMother.state(
        turned: {1: 1},
        placed: {0: (1, 0), 1: (0, 0)},
      );

      final lifted = state.withLifted(1);

      expect(lifted.isPlaced(1), isFalse);
      expect(lifted.board.occupied, {
        FitMother.at(1, 0): 0,
        FitMother.at(2, 0): 0,
      });
      expect(lifted.moves, 4);
    });

    test('should_refuse_relocation_when_piece_is_not_on_the_board', () {
      final state = FitMother.state();

      void attempt() => state.withRelocated(0, FitMother.at(1, 0));

      expect(attempt, throwsCheck('hexa-fit-cannot-place'));
    });
  });
}
