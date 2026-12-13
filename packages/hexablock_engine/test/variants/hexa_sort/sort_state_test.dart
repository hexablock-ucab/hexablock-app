import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/board_mother.dart';
import '../../support/sort_mother.dart';

void main() {
  test(
    'should_refuse_the_stack_when_it_is_placed_on_a_cell_that_holds_one',
    () {
      final state = SortMother.state({(0, 0): 'r'}, offered: 'c');

      void attempt() => state.withStackPlaced(0, SortMother.at(0, 0));

      expect(attempt, throwsCheck('sort-cell'));
    },
  );

  test('should_refuse_the_stack_when_it_is_placed_off_the_board', () {
    final state = SortMother.state({}, radius: 1);

    void attempt() => state.withStackPlaced(0, SortMother.at(3, 0));

    expect(attempt, throwsCheck('sort-cell'));
  });

  test('should_refuse_the_stack_when_its_slot_was_already_used', () {
    final state = SortMother.state({}).withStackPlaced(1, SortMother.at(0, 0));

    void attempt() => state.withStackPlaced(1, SortMother.at(1, 0));

    expect(attempt, throwsCheck('sort-slot'));
  });

  test('should_refuse_a_restored_tray_when_it_does_not_have_three_slots', () {
    final state = SortMother.state({});
    final twoSlots = SortMother.tray(['r', 'g']);

    SortState restoring() => SortState.restore(
      state.board,
      twoSlots,
      SortMother.trayOf(SortMother.level()),
      0,
      0,
      0,
    );

    expect(restoring, throwsCheck('tray-slots'));
  });

  test('should_refuse_the_points_when_they_would_lower_the_score', () {
    final state = SortMother.state({});

    void attempt() => state.withPointsAdded(-10);

    expect(attempt, throwsCheck('sort-points'));
  });
}
