import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/fake_clock.dart';
import '../../support/fit_mother.dart';
import '../../support/fit_test_api.dart';

void main() {
  group('HexaFitRules', () {
    test('should_win_when_the_pieces_cover_the_figure', () {
      final game = FitTestApi.newGame();

      game.whenSolving();

      expect(game.thenState.isCovered, isTrue);
      expect(game.thenPhase, PhaseKind.won);
      expect(game.thenOutcome.end, GameEnd.won);
      expect(game.thenOutcome.stat('moves'), 3);
    });

    test('should_keep_playing_when_the_figure_still_has_a_gap', () {
      final game = FitTestApi.newGame().givenRotated(1, 1);

      final placed = game.whenPlacing(1, 0, 0);

      expect(placed, isTrue);
      expect(game.thenState.isCovered, isFalse);
      expect(game.thenPhase, PhaseKind.playing);
      expect(game.thenOutcome.end, GameEnd.ongoing);
    });

    test('should_add_one_move_per_step_when_a_piece_turns', () {
      final game = FitTestApi.newGame();

      game.whenRotating(0, 3);

      expect(game.thenState.moves, 3);
    });

    test('should_turn_counter_clockwise_and_add_one_move_when_rotation_step_is_negative', () {
      final game = FitTestApi.newGame();

      final turned = game.whenRotating(0, -1);

      expect(turned, isTrue);
      expect(game.thenState.moves, 1);
      expect(game.thenState.pieces, hasLength(2));
      expect(game.thenState.freePieces.first.cells, {
        FitMother.at(0, 0),
        FitMother.at(1, -1),
      });
    });

    test(
      'should_relocate_a_placed_piece_in_one_move_when_another_spot_is_free',
      () {
        final game = FitTestApi.newGame().givenPlaced(0, 0, 0);

        final relocated = game.whenRelocating(0, 1, 0);

        expect(relocated, isTrue);
        expect(game.thenState.moves, 2);
        expect(game.thenState.board.isEmptyAt(FitMother.at(0, 0)), isTrue);
        expect(game.thenState.board.cellAt(FitMother.at(1, 0)), 0);
        expect(game.thenState.board.cellAt(FitMother.at(2, 0)), 0);
      },
    );

    test('should_refuse_relocation_when_target_is_same_spot', () {
      final game = FitTestApi.newGame().givenPlaced(0, 0, 0);

      final sameSpot = game.whenRelocating(0, 0, 0);

      expect(sameSpot, isFalse);
      expect(game.thenRejection, 'hexa-fit-cannot-place');
      expect(game.thenState.moves, 1);
    });

    test('should_refuse_relocation_when_piece_is_not_on_the_board', () {
      final game = FitTestApi.newGame();

      final freePiece = game.whenRelocating(0, 1, 0);

      expect(freePiece, isFalse);
      expect(game.thenRejection, 'hexa-fit-cannot-place');
      expect(game.thenState.moves, 0);
    });

    test('should_refuse_the_placement_when_the_piece_overlaps_another', () {
      final game = FitTestApi.newGame().givenPlaced(0, 0, 0);

      final overlaps = game.whenPlacing(1, 1, 0);

      expect(overlaps, isFalse);
      expect(game.thenRejection, 'hexa-fit-cannot-place');
      expect(game.thenState.moves, 1);
    });

    test('should_refuse_the_placement_when_the_piece_leaves_the_figure', () {
      final game = FitTestApi.newGame().givenPlaced(0, 0, 0);

      final leaves = game.whenPlacing(1, 2, 0);

      expect(leaves, isFalse);
      expect(game.thenRejection, 'hexa-fit-cannot-place');
      expect(game.thenState.moves, 1);
    });

    test('should_refuse_to_turn_a_piece_when_it_is_on_the_board', () {
      final game = FitTestApi.newGame().givenPlaced(0, 0, 0);

      final turned = game.whenRotating(0, 1);

      expect(turned, isFalse);
      expect(game.thenRejection, 'hexa-fit-rotate-off-board');
    });

    test('should_refuse_to_remove_a_piece_when_it_is_not_on_the_board', () {
      final game = FitTestApi.newGame();

      final removed = game.whenRemoving(1);

      expect(removed, isFalse);
      expect(game.thenRejection, 'hexa-fit-not-placed');
    });

    test('should_refuse_a_rotation_of_zero_steps_when_the_move_is_built', () {
      void attempt() => RotateFitPiece(0, 0);

      expect(
        attempt,
        throwsA(
          isA<InvalidValueError>().having(
            (e) => e.check,
            'check',
            'rotation-steps',
          ),
        ),
      );
    });
  });

  group('undo and redo', () {
    test(
      'should_bring_back_the_board_and_keep_the_moves_when_the_player_undoes',
      () {
        final game = FitTestApi.newGame().givenPlaced(0, 1, 0);

        final undone = game.whenUndoing();

        expect(undone, isTrue);
        expect(game.thenState.isPlaced(0), isFalse);
        expect(game.thenState.board.emptyCoordinates, hasLength(4));
        expect(game.thenState.moves, 1);
        expect(game.thenCapabilities.canRedo, isTrue);
      },
    );

    test('should_keep_the_moves_when_the_player_undoes_a_rotation', () {
      final game = FitTestApi.newGame().givenPlaced(0, 1, 0).givenRotated(1, 1);

      final undone = game.whenUndoing();

      expect(undone, isTrue);
      expect(game.thenState.moves, 2);
      expect(game.thenState.freePieces.last.cells, {
        FitMother.at(0, 0),
        FitMother.at(1, 0),
      });
    });

    test('should_bring_back_the_rotation_and_keep_the_moves_when_the_player_redoes', () {
      final game = FitTestApi.newGame()
          .givenPlaced(0, 1, 0)
          .givenRotated(1, 1)
          .givenUndone();

      final redone = game.whenRedoing();

      expect(redone, isTrue);
      expect(game.thenState.moves, 2);
      expect(game.thenState.freePieces.last.cells, {
        FitMother.at(0, 0),
        FitMother.at(0, 1),
      });
    });

    test(
      'should_count_one_more_move_when_a_piece_is_removed_after_undo_and_redo',
      () {
        final game = FitTestApi.newGame()
            .givenPlaced(0, 1, 0)
            .givenRotated(1, 1)
            .givenUndone()
            .givenRedone();

        final removed = game.whenRemoving(0);

        expect(removed, isTrue);
        expect(game.thenState.moves, 3);
        expect(game.thenState.isPlaced(0), isFalse);
        expect(game.thenState.freePieces.last.cells, {
          FitMother.at(0, 0),
          FitMother.at(0, 1),
        });
      },
    );

    test('should_clear_the_redo_when_a_new_move_is_accepted', () {
      final game = FitTestApi.newGame().givenPlaced(0, 1, 0).givenUndone();

      game.whenRotating(1, 1);

      expect(game.thenCapabilities.canRedo, isFalse);
      expect(game.thenState.isPlaced(0), isFalse);
    });

    test(
      'should_restore_previous_spot_in_one_step_when_relocation_is_undone',
      () {
        final game = FitTestApi.newGame()
            .givenPlaced(0, 0, 0)
            .givenRelocated(0, 1, 0);

        final undone = game.whenUndoing();

        expect(undone, isTrue);
        expect(game.thenState.moves, 2);
        expect(game.thenState.board.cellAt(FitMother.at(0, 0)), 0);
        expect(game.thenState.board.cellAt(FitMother.at(1, 0)), 0);
        expect(game.thenState.board.isEmptyAt(FitMother.at(2, 0)), isTrue);
      },
    );

    test(
      'should_move_piece_again_in_one_step_when_undone_relocation_is_redone',
      () {
        final game = FitTestApi.newGame()
            .givenPlaced(0, 0, 0)
            .givenRelocated(0, 1, 0)
            .givenUndone();

        final redone = game.whenRedoing();

        expect(redone, isTrue);
        expect(game.thenState.moves, 2);
        expect(game.thenState.board.isEmptyAt(FitMother.at(0, 0)), isTrue);
        expect(game.thenState.board.cellAt(FitMother.at(1, 0)), 0);
        expect(game.thenState.board.cellAt(FitMother.at(2, 0)), 0);
      },
    );

    test(
      'should_keep_the_covered_figure_when_the_player_undoes_after_a_win',
      () {
        final game = FitTestApi.newGame().givenSolved();

        game.whenUndoing();

        expect(game.thenPhase, PhaseKind.won);
        expect(game.thenState.isCovered, isTrue);
        expect(game.thenState.isPlaced(1), isTrue);
        expect(game.thenState.moves, 3);
      },
    );
  });

  group('time', () {
    test('should_count_from_the_first_move_and_skip_the_pause_when_the_level_is_solved', () {
      final game = FitTestApi.newGame()
          .givenTimePassed(const Duration(seconds: 50))
          .givenPlaced(0, 1, 0)
          .givenTimePassed(const Duration(seconds: 20))
          .givenPaused()
          .givenTimePassed(const Duration(seconds: 30))
          .givenResumed()
          .givenTimePassed(const Duration(milliseconds: 4700))
          .givenRotated(1, 1)
          .givenPlaced(1, 0, 0);

      game.whenTimePasses(const Duration(seconds: 99));

      expect(game.thenCapabilities.isTimed, isTrue);
      expect(game.thenCapabilities.hidesBoardWhilePaused, isTrue);
      expect(game.thenCapabilities.elapsedSeconds, 24);
    });
  });

  group('FitLevelProgress', () {
    final progress = FitMother.progress(
      level: FitMother.level(parMoves: 3, parSeconds: 30),
    );
    final at = DateTime.utc(2026, 12, 3);

    test('should_give_the_stars_of_the_level_when_the_figure_is_covered', () {
      final outcome = FitMother.outcome(moves: 3, seconds: 31);

      final result = progress.resultOf(outcome, at);

      expect(result.stats, {'stars': 2, 'moves': 3, 'seconds': 31});
    });

    test('should_earn_a_result_when_the_figure_is_covered', () {
      final outcome = FitMother.outcome(moves: 3, seconds: 31);

      final earns = progress.earnsResult(outcome);

      expect(earns, isTrue);
    });

    test('should_earn_nothing_when_the_figure_is_not_covered', () {
      final outcome = FitMother.outcome(end: GameEnd.ongoing, moves: 3);

      final earns = progress.earnsResult(outcome);

      expect(earns, isFalse);
    });

    test('should_rank_more_stars_better_when_the_other_has_fewer_moves', () {
      final candidate = FitMother.result(
        stars: 3,
        moves: 9,
        seconds: 99,
        day: 5,
      );
      final best = FitMother.result(stars: 2, moves: 3, seconds: 10, day: 1);

      final better = progress.isBetter(candidate, best);

      expect(better, isTrue);
    });

    test('should_rank_fewer_moves_better_when_the_stars_tie', () {
      final candidate = FitMother.result(
        stars: 3,
        moves: 3,
        seconds: 99,
        day: 5,
      );
      final best = FitMother.result(stars: 3, moves: 4, seconds: 10, day: 1);

      final better = progress.isBetter(candidate, best);

      expect(better, isTrue);
    });

    test('should_rank_fewer_seconds_better_when_the_stars_and_moves_tie', () {
      final candidate = FitMother.result(
        stars: 3,
        moves: 3,
        seconds: 80,
        day: 5,
      );
      final best = FitMother.result(stars: 3, moves: 3, seconds: 95, day: 1);

      final better = progress.isBetter(candidate, best);

      expect(better, isTrue);
    });

    test('should_rank_the_earlier_date_better_when_everything_else_ties', () {
      final candidate = FitMother.result(
        stars: 3,
        moves: 3,
        seconds: 80,
        day: 1,
      );
      final best = FitMother.result(stars: 3, moves: 3, seconds: 80, day: 5);

      final better = progress.isBetter(candidate, best);

      expect(better, isTrue);
    });

    test('should_not_rank_the_later_date_better_when_everything_else_ties', () {
      final candidate = FitMother.result(
        stars: 3,
        moves: 3,
        seconds: 80,
        day: 5,
      );
      final best = FitMother.result(stars: 3, moves: 3, seconds: 80, day: 1);

      final better = progress.isBetter(candidate, best);

      expect(better, isFalse);
    });

    test('should_refuse_a_result_when_its_date_is_not_utc', () {
      final outcome = FitMother.outcome(moves: 3);

      void attempt() => progress.resultOf(outcome, DateTime(2026, 12, 3));

      expect(attempt, throwsA(isA<InvalidValueError>()));
    });
  });

  group('FitState.restore and HexaFitFactory.resumed', () {
    test(
      'should_resume_with_elapsed_time_and_undo_redo_history_when_restored',
      () {
        final level = FitMother.level(parMoves: 5, parSeconds: 60);
        final clock = FakeClock();
        final originalFactory = HexaFitFactory(level, clock);
        final original = const GameAssembler().newGame(originalFactory);
        original.engine.submit(PlaceFitPiece(0, FitMother.at(1, 0)));
        clock.advance(const Duration(seconds: 12));
        original.engine.submit(RotateFitPiece(1, 1));
        original.capabilities.undo();
        final savedState = original.engine.state;
        final savedTime =
            (original.capabilities.timer! as GameStopwatch<FitState>).elapsed;
        final savedPast =
            (original.capabilities.redoable!
                    as RedoableSnapshotHistory<FitState, FitSnapshot>)
                .past;
        final savedFuture =
            (original.capabilities.redoable!
                    as RedoableSnapshotHistory<FitState, FitSnapshot>)
                .future;

        final resumedClock = FakeClock();
        final resumedFactory = HexaFitFactory.resumed(
          level,
          resumedClock,
          elapsed: savedTime,
          past: savedPast,
          future: savedFuture,
        );
        final resumed = const GameAssembler().resumeGame(
          resumedFactory,
          FitState.restore(
            savedState.board,
            savedState.pieces,
            savedState.placements,
            savedState.moves,
          ),
        );
        resumedClock.advance(const Duration(seconds: 8));

        expect(resumed.capabilities.elapsedSeconds, 20);
        expect(resumed.capabilities.canUndo, isTrue);
        expect(resumed.capabilities.canRedo, isTrue);
        expect(resumed.capabilities.redo(), isTrue);
        expect(resumed.engine.state.freePieces.last.cells, {
          FitMother.at(0, 0),
          FitMother.at(0, 1),
        });
        expect(resumed.capabilities.undo(), isTrue);
        expect(resumed.capabilities.undo(), isTrue);
        expect(resumed.engine.state.placements, isEmpty);
      },
    );

    test(
      'should_refuse_invalid_fit_restore_arguments_when_invariants_fail',
      () {
        final level = FitMother.level();
        final board = level.emptyBoard();
        final state = FitState.start(board, level.pieceSource());

        expect(
          () => FitState.restore(board, state.pieces, const {}, -1),
          throwsA(
            isA<InvalidValueError>().having(
              (e) => e.check,
              'check',
              'fit-moves',
            ),
          ),
        );
        expect(
          () => FitState.restore(board, const [], const {}, 0),
          throwsA(
            isA<InvalidValueError>().having(
              (e) => e.check,
              'check',
              'fit-pieces',
            ),
          ),
        );
        expect(
          () => FitState.restore(board, state.pieces, {
            99: FitMother.at(0, 0),
          }, 0),
          throwsA(
            isA<InvalidValueError>().having(
              (e) => e.check,
              'check',
              'fit-placements',
            ),
          ),
        );
        expect(
          () =>
              FitState.restore(board, state.pieces, {0: FitMother.at(1, 0)}, 1),
          throwsA(
            isA<InvalidValueError>().having(
              (e) => e.check,
              'check',
              'fit-board',
            ),
          ),
        );
        expect(
          () => HexaFitFactory.resumed(
            level,
            FakeClock(),
            elapsed: const Duration(seconds: -1),
          ),
          throwsA(
            isA<InvalidValueError>().having(
              (e) => e.check,
              'check',
              'stopwatch-elapsed',
            ),
          ),
        );
      },
    );

    test('should_refuse_relocation_when_target_overlaps_another_piece', () {
      final game = FitTestApi.onALine()
          .givenPlaced(0, 0, 0)
          .givenPlaced(1, 2, 0);

      final overlapping = game.whenRelocating(0, 1, 0);

      expect(overlapping, isFalse);
      expect(game.thenState.moves, 2);
      expect(game.thenState.board.cellAt(FitMother.at(0, 0)), 0);
      expect(game.thenState.board.cellAt(FitMother.at(2, 0)), 1);
    });

    test('should_refuse_relocation_when_target_leaves_the_figure', () {
      final game = FitTestApi.onALine().givenPlaced(0, 0, 0);

      final outside = game.whenRelocating(0, 5, 0);

      expect(outside, isFalse);
      expect(game.thenState.moves, 1);
      expect(game.thenState.board.cellAt(FitMother.at(0, 0)), 0);
    });
  });
}
