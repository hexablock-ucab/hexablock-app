import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/board_mother.dart';
import '../../support/lines_mother.dart';
import '../../support/lines_test_api.dart';

void main() {
  group('Hexa Lines game rules, scoring and factory (S2–S5)', () {
    test('should_create_a_sixty_one_cell_board_three_pieces_and_no_undo_when_a_new_game_starts', () {
      const radius = 4;

      final game = LinesTestApi.newGame(radius: radius);

      expect(game.thenBoardSize, 61);
      expect(game.thenOffered, hasLength(3));
      expect(game.thenCapabilities.canUndo, isFalse);
      expect(game.thenCapabilities.canRedo, isFalse);
      expect(game.thenCapabilities.isTimed, isFalse);
      expect(game.thenProgressModel, isA<HighScoreProgress>());
    });

    test(
      'should_refuse_undo_and_keep_the_placed_piece_when_undoing_a_lines_move',
      () {
        final game = LinesTestApi.onBoard(
          pieces: [
            LinesMother.monomino(color: TileColor.red),
            LinesMother.domino(),
            LinesMother.bar3(),
          ],
        ).givenMovesPlayed([(0, 0, 0)]);

        final undone = game.whenUndoing();

        expect(undone, isFalse);
        expect(game.thenOccupied, {BoardMother.at(0, 0): TileColor.red});
        expect(game.thenScore, 1);
      },
    );

    test(
      'should_fill_the_piece_cells_with_its_color_and_no_gravity_when_it_fits',
      () {
        final game = LinesTestApi.onBoard(
          pieces: [
            LinesMother.bar3(color: TileColor.cyan),
            LinesMother.monomino(),
            LinesMother.domino(),
          ],
        );

        final accepted = game.whenPlacing(0, -1, 0);

        expect(accepted, isTrue);
        expect(game.thenColorAt(-1, 0), TileColor.cyan);
        expect(game.thenColorAt(0, 0), TileColor.cyan);
        expect(game.thenColorAt(1, 0), TileColor.cyan);
        expect(game.thenScore, 3);
        expect(game.thenStreak, 0);
        expect(game.thenOffered.keys, [1, 2]);
        expect(game.thenLastEvents, isEmpty);
      },
    );

    test(
      'should_refuse_with_does_not_fit_when_a_piece_overlaps_an_occupied_cell',
      () {
        final game = LinesTestApi.onBoard(
          occupied: {(0, 0): TileColor.red},
          pieces: [
            LinesMother.bar3(color: TileColor.cyan),
            LinesMother.monomino(),
            LinesMother.domino(),
          ],
        );

        final accepted = game.whenPlacing(0, -1, 0);

        expect(accepted, isFalse);
        expect(game.thenRejection, 'hexa-lines-does-not-fit');
        expect(game.thenOccupied, {BoardMother.at(0, 0): TileColor.red});
        expect(game.thenOffered, hasLength(3));
      },
    );

    test(
      'should_refuse_with_does_not_fit_when_the_tray_slot_was_already_used',
      () {
        final game = LinesTestApi.onBoard(
          pieces: [
            LinesMother.monomino(),
            LinesMother.domino(),
            LinesMother.bar3(),
          ],
        ).givenMovesPlayed([(0, 0, 0)]);

        final accepted = game.whenPlacing(0, 1, 0);

        expect(accepted, isFalse);
        expect(game.thenRejection, 'hexa-lines-does-not-fit');
        expect(game.thenOffered.keys, [1, 2]);
      },
    );

    test('should_clear_a_short_edge_row_of_mixed_colors_when_completed', () {
      final game = LinesTestApi.onBoard(
        occupied: {
          (0, -4): TileColor.cyan,
          (1, -4): TileColor.cyan,
          (2, -4): TileColor.cyan,
          (3, -4): TileColor.cyan,
        },
        pieces: [
          LinesMother.monomino(color: TileColor.red),
          LinesMother.domino(),
          LinesMother.bar3(),
        ],
      );

      final accepted = game.whenPlacing(0, 4, -4);

      expect(accepted, isTrue);
      expect(game.thenOccupied, isEmpty);
      expect(game.thenScore, 11);
      expect(game.thenStreak, 1);
      expect(game.thenLastEvents, hasLength(1));
      expect(game.thenLastEvents.single.kind, 'lines-cleared');
      expect(game.thenLastEvents.single.cells.toSet(), {
        BoardMother.at(0, -4),
        BoardMother.at(1, -4),
        BoardMother.at(2, -4),
        BoardMother.at(3, -4),
        BoardMother.at(4, -4),
      });
    });

    test('should_clear_two_crossing_lines_and_the_shared_cell_once_when_both_complete', () {
      final game = LinesTestApi.onBoard(
        occupied: {
          (1, -4): TileColor.cyan,
          (2, -4): TileColor.cyan,
          (3, -4): TileColor.cyan,
          (4, -4): TileColor.cyan,
          for (var r = -3; r <= 4; r++) (0, r): TileColor.yellow,
        },
        pieces: [
          LinesMother.monomino(color: TileColor.red),
          LinesMother.domino(),
          LinesMother.bar3(),
        ],
      );

      game.whenPlacing(0, 0, -4);

      expect(game.thenOccupied, isEmpty);
      expect(game.thenScore, 41);
      expect(game.thenLastEvents.single.cells, hasLength(13));
    });

    test(
      'should_say_it_cleared_two_lines_when_one_piece_completes_a_combo_of_two',
      () {
        final game = LinesTestApi.onBoard(
          occupied: {
            (1, -4): TileColor.cyan,
            (2, -4): TileColor.cyan,
            (3, -4): TileColor.cyan,
            (4, -4): TileColor.cyan,
            for (var r = -3; r <= 4; r++) (0, r): TileColor.yellow,
          },
          pieces: [
            LinesMother.monomino(color: TileColor.red),
            LinesMother.domino(),
            LinesMother.bar3(),
          ],
        );

        game.whenPlacing(0, 0, -4);

        expect(game.thenLastEvents.single.kind, 'lines-cleared');
        expect(game.thenLastEvents.single.amount, 2);
      },
    );

    test('should_clear_three_lines_when_piece_completes_all_axes', () {
      final game = LinesTestApi.onBoard(
        radius: 2,
        occupied: {
          (-2, 0): TileColor.red,
          (-1, 0): TileColor.red,
          (1, 0): TileColor.red,
          (2, 0): TileColor.red,
          (-2, 2): TileColor.cyan,
          (-1, 1): TileColor.cyan,
          (1, -1): TileColor.cyan,
          (2, -2): TileColor.cyan,
          (0, -2): TileColor.green,
          (0, -1): TileColor.green,
          (0, 1): TileColor.green,
          (0, 2): TileColor.green,
        },
        pieces: [
          LinesMother.monomino(color: TileColor.violet),
          LinesMother.domino(),
          LinesMother.bar3(),
        ],
      );

      game.whenPlacing(0, 0, 0);

      expect(game.thenOccupied, isEmpty);
      expect(game.thenScore, 91);
      expect(game.thenStreak, 1);
      expect(game.thenLastEvents.single.cells, hasLength(13));
    });

    test('should_score_combo_and_streak_and_refill_the_tray_when_playing_four_moves', () {
      final triangle3 = LinesMother.piece(const [
        [0, 0],
        [0, -1],
        [1, -1],
      ]);
      final diagonalBar4 = LinesMother.piece(const [
        [0, 0],
        [1, -1],
        [2, -2],
        [3, -3],
      ]);
      final game = LinesTestApi.onBoard(
        occupied: {
          (0, -4): TileColor.cyan,
          (1, -4): TileColor.cyan,
          (2, -4): TileColor.cyan,
          for (final q in [-1, 0, 1, 3, 4]) (q, -3): TileColor.green,
          for (final r in [-2, -1, 0, 1, 2]) (2, r): TileColor.orange,
          for (final q in [-4, -3, -2, -1, 0, 1]) (q, -1 - q): TileColor.violet,
          for (final q in [-4, -3, -2, -1]) (q, 4): TileColor.yellow,
        },
        pieces: [
          LinesMother.domino(),
          triangle3,
          diagonalBar4,
          LinesMother.monomino(),
          LinesMother.domino(),
          LinesMother.bar3(),
        ],
      );

      game.whenPlayingSequence([(0, 3, -4), (1, 2, -3), (2, 1, 3), (0, 0, 4)]);

      expect(game.thenScore, 240);
      expect(game.thenStreak, 1);
      expect(game.thenOccupied, isEmpty);
      expect(game.thenOffered.keys, [1, 2]);
    });

    test('should_end_lost_and_report_the_score_when_no_offered_piece_fits', () {
      final game = LinesTestApi.onBoard(
        radius: 1,
        occupied: {
          (1, 0): TileColor.red,
          (-1, 1): TileColor.green,
          (0, -1): TileColor.cyan,
        },
        pieces: [
          LinesMother.monomino(color: TileColor.yellow),
          LinesMother.bar3(),
          LinesMother.bar3(),
        ],
      );

      game.whenPlacing(0, 0, 0);

      expect(game.thenPhase, PhaseKind.lost);
      expect(game.thenOutcome.end, GameEnd.lost);
      expect(game.thenOutcome.stats, {'score': 1});
    });

    test('should_produce_the_same_trays_board_and_score_when_replayed_with_the_same_seed', () {
      const moves = [(0, -4, 0), (1, -4, 2), (2, 0, -4), (0, 0, 1)];
      final first = LinesTestApi.newGame(seed: 42).givenMovesPlayed(moves);
      final second = LinesTestApi.newGame(seed: 42);

      second.whenPlayingSequence(moves);

      expect(second.thenOccupied, first.thenOccupied);
      expect(second.thenScore, first.thenScore);
      expect(
        second.thenOffered.map((k, v) => MapEntry(k, v.cells)),
        first.thenOffered.map((k, v) => MapEntry(k, v.cells)),
      );
    });

    test('should_draw_the_same_next_tray_when_resumed_from_the_saved_source_cursor', () {
      final uninterrupted = LinesTestApi.newGame(seed: 99)
          .givenMovesPlayed([(0, -4, 0), (1, -4, 2), (2, 0, -4)]);
      final resumed = LinesTestApi.newGame(seed: 99)
          .givenMovesPlayed([(0, -4, 0), (1, -4, 2)])
          .givenResumedFromCursor();

      resumed.whenPlacing(2, 0, -4);

      expect(resumed.thenScore, uninterrupted.thenScore);
      expect(
        resumed.thenOffered.map((k, v) => MapEntry(k, v.cells)),
        uninterrupted.thenOffered.map((k, v) => MapEntry(k, v.cells)),
      );
    });

    test('should_place_a_piece_near_the_edge_when_its_cells_fit_even_if_its_origin_is_off_board', () {
      final shiftedDomino = LinesMother.piece(const [
        [1, 0],
        [2, 0],
      ], color: TileColor.green);
      final game = LinesTestApi.onBoard(
        pieces: [shiftedDomino, LinesMother.monomino(), LinesMother.domino()],
      );

      final accepted = game.whenPlacing(0, -5, 0);

      expect(accepted, isTrue);
      expect(game.thenColorAt(-4, 0), TileColor.green);
      expect(game.thenColorAt(-3, 0), TileColor.green);
    });

    test('should_report_room_left_when_a_piece_fits_only_with_its_origin_off_board', () {
      const free = {(-4, 0), (-3, 0)};
      final shiftedDomino = LinesMother.piece(const [
        [1, 0],
        [2, 0],
      ]);
      final state = LinesMother.rawState(
        onBoard: LinesMother.board(
          occupied: {
            for (final at in LinesMother.board().coordinates)
              if (!free.contains((at.component(0), at.component(1))))
                (at.component(0), at.component(1)): TileColor.red,
          },
        ),
        withTray: LinesMother.tray([
          shiftedDomino,
          shiftedDomino,
          shiftedDomino,
        ]),
      );

      final fits = state.anyPieceFits;

      expect(fits, isTrue);
    });
  });
}
