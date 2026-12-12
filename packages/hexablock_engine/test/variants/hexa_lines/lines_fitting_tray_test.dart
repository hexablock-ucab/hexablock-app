import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/lines_mother.dart';
import '../../support/lines_test_api.dart';

/// Each new tray brings a piece that fits while the catalog has one
/// (LINES-6; FR-31, FR-35, NFR-05).
void main() {
  final bar = LinesMother.bar3();
  final single = LinesMother.monomino();

  group('Hexa Lines trays', () {
    test('should_draw_the_tray_again_when_none_of_its_pieces_fits', () {
      final api = LinesTestApi.withOneEmptyCell(
        pieces: [bar, bar, bar, bar, single, bar],
      );

      expect(api.thenOfferedSizes, [3, 1, 3]);
    });

    test('should_keep_the_first_tray_drawn_when_one_of_its_pieces_fits', () {
      final api = LinesTestApi.withOneEmptyCell(
        pieces: [bar, bar, single, single, single, single],
      );

      expect(api.thenOfferedSizes, [3, 3, 1]);
    });

    test('should_bring_a_piece_that_fits_when_the_last_one_is_used', () {
      final wide = LinesMother.bar5();
      final api = LinesTestApi.onBoard(
        radius: 1,
        pieces: [single, single, single, wide, wide, wide, wide, bar, wide],
      ).givenMovesPlayed([(0, -1, 1), (1, 1, -1)]);

      api.whenPlacing(2, 0, 1);

      expect(api.thenOfferedSizes, [5, 3, 5]);
      expect(api.thenPhase, PhaseKind.playing);
    });

    test('should_end_lost_when_no_piece_of_the_catalog_fits', () {
      final api = LinesTestApi.withOnlySingleCellsFree(
        catalog: [bar, LinesMother.domino()],
      );

      api.whenPlayingSequence([(0, 0, 0), (1, 1, 1), (2, -1, -1)]);

      expect(api.thenPhase, PhaseKind.lost);
    });

    test('should_draw_the_same_tray_when_resumed_before_a_repeated_draw', () {
      final catalog = [for (var i = 0; i < 20; i++) bar, single];
      const moves = [(0, 0, 0), (1, 1, 1)];
      const last = (2, -1, -1);
      final straight = LinesTestApi.withOnlySingleCellsFree(catalog: catalog)
          .givenMovesPlayed([...moves, last]);
      final resumed = LinesTestApi.withOnlySingleCellsFree(catalog: catalog)
          .givenMovesPlayed(moves)
          .givenResumedFromCursor(catalog: catalog);

      resumed.whenPlayingSequence([last]);

      expect(straight.thenOfferedSizes, contains(1));
      expect(resumed.thenOfferedSizes, straight.thenOfferedSizes);
      expect(resumed.thenCursor, straight.thenCursor);
    });
  });
}
