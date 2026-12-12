import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/board_mother.dart';
import '../support/game_engine_test_api.dart';

void main() {
  group('the game cycle (S5)', () {
    test('should_place_the_piece_and_notify_one_applied_change_when_a_valid_move_is_submitted', () {
      final game = GameEngineTestApi.newGame(pieces: [2, 4, 8]);

      final accepted = game.whenPlacing(0, 0);

      expect(accepted, isTrue);
      expect(game.thenBoard, {BoardMother.at(0, 0): BoardMother.tile(2)});
      expect(game.thenMoves, 1);
      expect(game.thenChanges, hasLength(1));
      final change = game.thenLastChange;
      expect(change.cause, ChangeCause.moveApplied);
      expect(change.before.moves, 0);
      expect(change.after.moves, 1);
      expect(change.events, isEmpty);
      expect(change.phase, PhaseKind.playing);
      expect(change.rejection, isEmpty);
    });

    test('should_clear_the_row_score_its_cells_and_publish_the_event_when_a_move_completes_a_row', () {
      final game = GameEngineTestApi.newGame(pieces: [2, 4, 8]).givenPlacedAt([
        [0, -1],
      ]);

      game.whenPlacing(1, -1);

      expect(game.thenBoard, isEmpty);
      expect(game.thenScore, 2);
      final events = game.thenLastChange.events;
      expect(events, hasLength(1));
      expect(events.single.kind, 'rows-cleared');
      expect(events.single.cells.toSet(), {
        BoardMother.at(0, -1),
        BoardMother.at(1, -1),
      });
    });

    test(
      'should_change_nothing_and_notify_the_rejection_when_the_cell_is_taken',
      () {
        final game = GameEngineTestApi.newGame(pieces: [2, 4, 8])
            .givenPlacedAt([
              [0, 0],
            ]);

        final accepted = game.whenPlacing(0, 0);

        expect(accepted, isFalse);
        expect(game.thenBoard, {BoardMother.at(0, 0): BoardMother.tile(2)});
        expect(game.thenMoves, 1);
        final change = game.thenLastChange;
        expect(change.cause, ChangeCause.moveRejected);
        expect(change.rejection, 'test.cell-taken');
        expect(change.after, same(change.before));
        expect(change.phase, PhaseKind.playing);
      },
    );

    test(
      'should_refuse_the_move_without_notifying_when_the_game_is_paused',
      () {
        final game = GameEngineTestApi.newGame().givenPaused();

        final accepted = game.whenPlacing(0, 0);

        expect(accepted, isFalse);
        expect(game.thenBoard, isEmpty);
        expect(game.thenChanges.map((c) => c.cause), [ChangeCause.paused]);
      },
    );

    test('should_refuse_the_move_without_notifying_when_the_game_is_won', () {
      final game = GameEngineTestApi.newGame(target: 2).givenPlacedAt([
        [0, -1],
        [1, -1],
      ]);

      final accepted = game.whenPlacing(0, 0);

      expect(accepted, isFalse);
      expect(game.thenPhase, PhaseKind.won);
      expect(game.thenBoard, isEmpty);
      expect(game.thenChanges, hasLength(2));
    });

    test('should_refuse_the_move_without_notifying_when_the_game_is_lost', () {
      final game = GameEngineTestApi.newGame(pieces: [4]).givenPlacedAt([
        [0, 0],
      ]);

      final accepted = game.whenPlacing(1, 0);

      expect(accepted, isFalse);
      expect(game.thenPhase, PhaseKind.lost);
      expect(game.thenChanges, hasLength(1));
    });

    test(
      'should_end_lost_and_measure_score_and_moves_when_no_piece_is_left',
      () {
        final game = GameEngineTestApi.newGame(pieces: [4]);

        game.whenPlacing(0, 0);

        expect(game.thenPhase, PhaseKind.lost);
        expect(game.thenLastChange.phase, PhaseKind.lost);
        expect(game.thenOutcome.end, GameEnd.lost);
        expect(game.thenOutcome.stats, {'score': 0, 'moves': 1});
      },
    );

    test('should_notify_nothing_to_a_listener_when_it_was_removed', () {
      final game = GameEngineTestApi.newGame().givenListenerRemoved();

      game.whenPlacing(0, 0);

      expect(game.thenMoves, 1);
      expect(game.thenChanges, isEmpty);
    });

    test('should_answer_whether_a_move_fits_without_changing_state_or_notifying_when_queried', () {
      final game = GameEngineTestApi.newGame(pieces: [2, 4]).givenPlacedAt([
        [0, 0],
      ]);

      final fitsEmpty = game.whenCheckingPlacement(1, 0);
      final fitsTaken = game.whenCheckingPlacement(0, 0);
      game.whenPausing();
      final fitsWhilePaused = game.whenCheckingPlacement(1, 0);

      expect(fitsEmpty, isTrue);
      expect(fitsTaken, isFalse);
      expect(fitsWhilePaused, isFalse);
      expect(game.thenMoves, 1);
      expect(game.thenBoard, {BoardMother.at(0, 0): BoardMother.tile(2)});
      expect(game.thenChanges.map((c) => c.cause), [
        ChangeCause.moveApplied,
        ChangeCause.paused,
      ]);
    });
  });

  group('the assembler (S12)', () {
    test('should_answer_the_engine_its_observing_capabilities_and_the_progress_model_when_a_new_game_is_assembled', () {
      final game = GameEngineTestApi.newGame(undo: true, timed: true);

      game.whenPlacing(0, 0);

      expect(game.thenPhase, PhaseKind.playing);
      expect(game.thenCapabilities.canUndo, isTrue);
      expect(game.thenCapabilities.isTimed, isTrue);
      expect(game.thenProgressModel.earnsResult(game.thenOutcome), isTrue);
    });

    test('should_continue_from_the_saved_state_when_a_game_is_resumed', () {
      final original = GameEngineTestApi.newGame(seed: 11).givenPlacedAt([
        [0, 0],
        [1, 0],
      ]);

      final resumed = original.whenResumedInANewSession();

      expect(resumed.thenPhase, PhaseKind.playing);
      expect(resumed.thenBoard, original.thenBoard);
      expect(resumed.thenScore, original.thenScore);
      expect(resumed.thenMoves, 2);
    });

    test('should_draw_the_piece_the_saved_game_would_have_drawn_when_a_resumed_game_moves', () {
      final unsaved = GameEngineTestApi.newGame(seed: 11).givenPlacedAt([
        [0, 0],
        [1, 0],
        [-1, 1],
      ]);
      final resumed = GameEngineTestApi.newGame(seed: 11).givenPlacedAt([
        [0, 0],
        [1, 0],
      ]).givenResumedInANewSession();

      resumed.whenPlacing(-1, 1);

      expect(resumed.thenTileAt(-1, 1), unsaved.thenTileAt(-1, 1));
      expect(resumed.thenBoard, unsaved.thenBoard);
    });
  });
}
