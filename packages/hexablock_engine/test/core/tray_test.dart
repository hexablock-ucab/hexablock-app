import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/board_mother.dart';
import '../support/game_mother.dart';

void main() {
  group('Tray (S1)', () {
    test('should_offer_one_piece_per_slot_in_draw_order_when_an_empty_tray_is_refilled', () {
      final tray = GameMother.emptyTray(4);

      final refill = tray.refilled(GameMother.fixedSource([2, 4, 8, 16, 32]));

      expect(refill.tray.offered, {
        0: BoardMother.tile(2),
        1: BoardMother.tile(4),
        2: BoardMother.tile(8),
        3: BoardMother.tile(16),
      });
      expect(refill.tray.capacity, 4);
      expect(refill.source.cursor, 4);
    });

    test('should_keep_the_other_pieces_offered_when_one_slot_is_taken', () {
      final tray = GameMother.tray([2, 4, 8]);

      final taken = tray.taken(1);

      expect(taken.offered, {0: BoardMother.tile(2), 2: BoardMother.tile(8)});
      expect(taken.hasPieceAt(1), isFalse);
      expect(taken.isEmpty, isFalse);
    });

    test('should_be_empty_when_every_slot_was_taken', () {
      final tray = GameMother.tray([2, null, 8]).taken(0);

      final taken = tray.taken(2);

      expect(taken.isEmpty, isTrue);
      expect(taken.offered, isEmpty);
    });

    test('should_refuse_a_tray_when_its_capacity_is_below_one', () {
      const capacity = 0;

      Tray<Object> creating() => GameMother.emptyTray(capacity);

      expect(creating, throwsCheck('tray-slots'));
    });

    test('should_throw_state_error_when_an_empty_slot_is_taken', () {
      final tray = GameMother.tray([null, 4, 8]);

      Tray<Object> taking() => tray.taken(0);

      expect(taking, throwsStateError);
    });

    test('should_give_the_same_trays_when_two_sources_have_the_same_seed', () {
      final first = GameMother.emptyTray(3)
          .refilled(GameMother.seededSource(7));
      final again = first.tray.taken(0).taken(1).taken(2);
      final expected = again.refilled(first.source).tray.offered;
      final second = GameMother.emptyTray(3)
          .refilled(GameMother.seededSource(7));

      final refilled = second.tray
          .taken(0)
          .taken(1)
          .taken(2)
          .refilled(second.source);

      expect(refilled.tray.offered, expected);
      expect(second.tray.offered, first.tray.offered);
    });
  });
}
