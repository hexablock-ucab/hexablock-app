import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/board_mother.dart';
import '../support/game_engine_test_api.dart';
import '../support/game_mother.dart';

void main() {
  group('undo and redo (S7)', () {
    test('should_restore_board_and_score_and_keep_counting_moves_when_a_move_is_undone', () {
      final game = GameEngineTestApi.newGame(pieces: [2, 4, 8], undo: true)
          .givenPlacedAt([
            [0, -1],
            [1, -1],
          ]);

      final undone = game.whenUndoing();

      expect(undone, isTrue);
      expect(game.thenBoard, {BoardMother.at(0, -1): BoardMother.tile(2)});
      expect(game.thenScore, 0);
      expect(game.thenMoves, 2);
      expect(game.thenLastChange.cause, ChangeCause.restored);
      expect(game.thenCapabilities.canUndo, isTrue);
    });

    test('should_draw_the_undone_piece_again_when_a_move_follows_an_undo', () {
      final unsaved = GameEngineTestApi.newGame(seed: 5).givenPlacedAt([
        [0, 0],
        [1, 0],
      ]);
      final game = GameEngineTestApi.newGame(seed: 5, undo: true).givenPlacedAt(
        [
          [0, 0],
          [-1, 0],
        ],
      ).givenUndone();

      game.whenPlacing(1, 0);

      expect(game.thenBoard, unsaved.thenBoard);
      expect(game.thenMoves, 3);
    });

    test(
      'should_keep_only_the_last_snapshot_when_the_history_limit_is_one',
      () {
        final game = GameEngineTestApi.newGame(undo: true, undoLimit: 1)
            .givenPlacedAt([
              [0, 0],
              [1, 0],
            ])
            .givenUndone();

        final undone = game.whenUndoing();

        expect(undone, isFalse);
        expect(game.thenCapabilities.canUndo, isFalse);
        expect(game.thenBoard.keys, [BoardMother.at(0, 0)]);
      },
    );

    test('should_bring_back_the_undone_move_when_it_is_redone', () {
      final unsaved = GameEngineTestApi.newGame(seed: 3).givenPlacedAt([
        [0, 0],
        [1, 0],
      ]);
      final game = GameEngineTestApi.newGame(seed: 3, redo: true).givenPlacedAt(
        [
          [0, 0],
          [1, 0],
        ],
      ).givenUndone();

      final redone = game.whenRedoing();

      expect(redone, isTrue);
      expect(game.thenBoard, unsaved.thenBoard);
      expect(game.thenMoves, 2);
      expect(game.thenCapabilities.canRedo, isFalse);
      expect(game.thenCapabilities.canUndo, isTrue);
    });

    test('should_clear_redo_when_a_new_move_follows_an_undo', () {
      final game = GameEngineTestApi.newGame(redo: true).givenPlacedAt([
        [0, 0],
        [1, 0],
      ]).givenUndone();

      game.whenPlacing(-1, 0);

      expect(game.thenCapabilities.canRedo, isFalse);
      expect(game.thenBoard, hasLength(2));
    });

    test('should_return_false_when_the_engine_refuses_the_restore', () {
      final game = GameEngineTestApi.newGame(pieces: [2, 4], undo: true)
          .givenPlacedAt([
            [0, 0],
          ])
          .givenPaused();

      final undone = game.whenUndoing();

      expect(undone, isFalse);
      expect(game.thenBoard, {BoardMother.at(0, 0): BoardMother.tile(2)});
      expect(game.thenCapabilities.canUndo, isTrue);
    });

    test(
      'should_keep_the_snapshot_and_the_state_when_undo_is_asked_while_paused',
      () {
        final game = GameEngineTestApi.newGame(pieces: [2, 4], undo: true)
            .givenPlacedAt([
              [0, 0],
            ])
            .givenPaused();

        final undone = game.whenUndoing();

        expect(undone, isFalse);
        expect(game.thenBoard, {BoardMother.at(0, 0): BoardMother.tile(2)});
        expect(game.thenCapabilities.canUndo, isTrue);
        expect(game.thenLastChange.cause, ChangeCause.paused);
      },
    );

    test('should_keep_redo_empty_when_undo_is_asked_while_paused_in_a_redoable_game', () {
      final game = GameEngineTestApi.newGame(redo: true).givenPlacedAt([
        [0, 0],
      ]).givenPaused();

      final undone = game.whenUndoing();

      expect(undone, isFalse);
      expect(game.thenCapabilities.canUndo, isTrue);
      expect(game.thenCapabilities.canRedo, isFalse);
      expect(game.thenBoard.keys, [BoardMother.at(0, 0)]);
    });

    test('should_keep_both_stacks_when_redo_is_asked_while_paused', () {
      final game = GameEngineTestApi.newGame(redo: true)
          .givenPlacedAt([
            [0, 0],
          ])
          .givenUndone()
          .givenPaused();

      final redone = game.whenRedoing();

      expect(redone, isFalse);
      expect(game.thenBoard, isEmpty);
      expect(game.thenCapabilities.canRedo, isTrue);
      expect(game.thenCapabilities.canUndo, isFalse);
    });

    test('should_not_rewind_when_the_game_is_over', () {
      final game = GameEngineTestApi.newGame(target: 2, undo: true)
          .givenPlacedAt([
            [0, -1],
            [1, -1],
          ]);

      final undone = game.whenUndoing();

      expect(undone, isFalse);
      expect(game.thenPhase, PhaseKind.won);
      expect(game.thenScore, 2);
      expect(game.thenCapabilities.canUndo, isTrue);
    });

    test('should_answer_false_when_there_is_nothing_to_undo', () {
      final game = GameEngineTestApi.newGame(redo: true);

      final undone = game.whenUndoing();

      expect(undone, isFalse);
      expect(game.thenChanges, isEmpty);
    });

    test('should_keep_both_stacks_empty_when_a_history_without_snapshots_is_undone', () {
      final history = GameMother.redoableHistory();

      final undone = history.undo();

      expect(undone, isFalse);
      expect(history.canUndo, isFalse);
      expect(history.canRedo, isFalse);
    });

    test('should_keep_both_stacks_empty_when_a_history_without_snapshots_is_redone', () {
      final history = GameMother.redoableHistory();

      final redone = history.redo();

      expect(redone, isFalse);
      expect(history.canUndo, isFalse);
      expect(history.canRedo, isFalse);
    });

    test('should_answer_false_and_change_nothing_when_a_game_without_undo_is_undone', () {
      final game = GameEngineTestApi.newGame(pieces: [2, 4]).givenPlacedAt([
        [0, 0],
      ]);

      final undone = game.whenUndoing();

      expect(undone, isFalse);
      expect(game.thenCapabilities.canUndo, isFalse);
      expect(game.thenBoard, {BoardMother.at(0, 0): BoardMother.tile(2)});
    });

    test('should_answer_false_and_change_nothing_when_a_game_without_redo_is_redone', () {
      final game = GameEngineTestApi.newGame(pieces: [2, 4], undo: true)
          .givenPlacedAt([
            [0, 0],
          ])
          .givenUndone();

      final redone = game.whenRedoing();

      expect(redone, isFalse);
      expect(game.thenCapabilities.canRedo, isFalse);
      expect(game.thenBoard, isEmpty);
    });

    test('should_restore_past_and_future_snapshots_when_rebuilding_redoable_history', () {
      final original = GameMother.redoableHistory();
      final engine = GameMother.newGame().engine;
      final initial = engine.state;
      final s1 = initial.toSnapshot();
      final s2 = initial.toSnapshot();

      final restored = RedoableSnapshotHistory.restored(
        engine,
        initial,
        [s1],
        [s2],
      );

      expect(original.past, isEmpty);
      expect(restored.past, hasLength(1));
      expect(restored.future, hasLength(1));
      expect(restored.canUndo, isTrue);
      expect(restored.canRedo, isTrue);
    });

    test('should_refuse_restored_history_when_past_exceeds_limit', () {
      final engine = GameMother.newGame().engine;
      final initial = engine.state;
      final snap = initial.toSnapshot();

      void attempt() =>
          SnapshotHistory.restored(engine, initial, [snap, snap], 1);

      expect(
        attempt,
        throwsA(
          isA<InvalidValueError>().having(
            (e) => e.check,
            'check',
            'history-limit',
          ),
        ),
      );
    });
  });
}
