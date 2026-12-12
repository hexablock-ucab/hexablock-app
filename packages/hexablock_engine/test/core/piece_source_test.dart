import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/board_mother.dart';
import '../support/game_mother.dart';
import '../support/test_tile.dart';

// The first [count] pieces of [source], in order, and the source after them.
({List<TestTile> pieces, IPieceSource<TestTile> rest}) _drawn(
  IPieceSource<TestTile> source,
  int count,
) {
  var rest = source;
  final pieces = <TestTile>[];
  for (var i = 0; i < count; i++) {
    final draw = rest.next();
    pieces.add(draw.piece);
    rest = draw.rest;
  }
  return (pieces: pieces, rest: rest);
}

void main() {
  group('piece sources (S9)', () {
    test('should_give_the_same_pieces_when_two_sources_have_the_same_seed', () {
      final expected = _drawn(GameMother.seededSource(42), 8).pieces;
      final second = GameMother.seededSource(42);

      final drawn = _drawn(second, 8);

      expect(drawn.pieces, expected);
      expect(drawn.rest.isExhausted, isFalse);
    });

    test('should_give_other_pieces_when_the_seed_differs', () {
      final withSeedOne = _drawn(GameMother.seededSource(1), 8).pieces;
      final withSeedTwo = GameMother.seededSource(2);

      final drawn = _drawn(withSeedTwo, 8).pieces;

      expect(drawn, isNot(withSeedOne));
    });

    test('should_give_the_pieces_it_would_have_given_when_a_seeded_source_is_restored_at_its_cursor', () {
      final source = GameMother.seededSource(42);
      final expected = _drawn(source, 6).pieces.sublist(3);
      final cursor = _drawn(source, 3).rest.cursor;

      final restored = source.restoredAt(cursor);

      expect(_drawn(restored, 3).pieces, expected);
      expect(restored.cursor, cursor);
    });

    test('should_deliver_the_pieces_in_order_and_be_exhausted_after_the_last_when_the_source_is_fixed', () {
      final source = GameMother.fixedSource([2, 4, 8]);

      final drawn = _drawn(source, 3);

      expect(drawn.pieces, [
        BoardMother.tile(2),
        BoardMother.tile(4),
        BoardMother.tile(8),
      ]);
      expect(drawn.rest.isExhausted, isTrue);
      expect(drawn.rest.cursor, 3);
      expect(source.isExhausted, isFalse);
      expect(source.cursor, 0);
    });

    test('should_refuse_to_draw_when_a_fixed_source_is_exhausted', () {
      final exhausted = _drawn(GameMother.fixedSource([2]), 1).rest;

      PieceDraw<TestTile> drawing() => exhausted.next();

      expect(drawing, throwsStateError);
    });

    test('should_give_the_remaining_pieces_when_a_fixed_source_is_restored_at_a_cursor', () {
      final source = GameMother.fixedSource([2, 4, 8]);

      final restored = source.restoredAt(1);

      expect(_drawn(restored, 2).pieces, [
        BoardMother.tile(4),
        BoardMother.tile(8),
      ]);
    });
  });
}
