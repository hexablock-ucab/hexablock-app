import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/apply_move_test_api.dart';
import '../support/in_memory_ports.dart';
import '../support/progress_mother.dart';

void main() {
  group('Hexa Fit sessions and use cases', () {
    test('should_emit_a_move_and_a_restore_effect_when_a_piece_is_placed_and_undone', () async {
      final api = ApplyMoveTestApi();
      await api.whenPlayerStarts('hexa-fit', levelId: 'hexa-fit-001');
      await api.whenPlayerActs(PlayerIntent.drop(0, [0, 0]));
      final placed = api.audioListener.updates.last.effects.map((e) => e.kind);

      api.undoMove.execute();

      expect(placed, contains('move-applied'));
      expect(api.audioListener.updates.last.effects.map((e) => e.kind), [
        'state-restored',
      ]);
    });

    test(
      'should_offer_nothing_to_undo_or_redo_when_an_unlocked_fit_level_opens',
      () async {
        final api = ApplyMoveTestApi();

        final start = await api.whenPlayerStarts(
          'hexa-fit',
          levelId: 'hexa-fit-001',
        );

        expect(start.isLocked, isFalse);
        expect(start.view.canUndo, isFalse);
        expect(start.view.canRedo, isFalse);
      },
    );

    test(
      'should_ignore_the_gesture_when_hexa_fit_does_not_understand_it',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenAFitLevelStarted();

        final ignored = await api.whenPlayerActs(PlayerIntent.swipe(0));

        expect(ignored.isOver, isFalse);
      },
    );

    test('should_allow_undo_when_a_fit_piece_is_rotated', () async {
      final api = ApplyMoveTestApi();
      await api.givenAFitLevelStarted();

      await api.whenPlayerActs(PlayerIntent.rotate(0));

      expect(api.sessions.active.view.canUndo, isTrue);
    });

    test('should_allow_redo_when_the_rotation_is_undone', () async {
      final api = ApplyMoveTestApi();
      await api.givenAFitPieceRotated();

      final undone = api.undoMove.execute();

      expect(undone, isTrue);
      expect(api.sessions.active.view.canRedo, isTrue);
    });

    test(
      'should_turn_the_piece_again_when_the_undone_rotation_is_redone',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenAFitRotationUndone();

        final redone = api.redoMove.execute();

        expect(redone, isTrue);
      },
    );

    test('should_undo_again_when_the_redone_rotation_is_undone', () async {
      final api = ApplyMoveTestApi();
      await api.givenAFitRotationRedone();

      final undone = api.undoMove.execute();

      expect(undone, isTrue);
    });

    test('should_hide_the_board_when_a_fit_level_is_paused', () async {
      final api = ApplyMoveTestApi();
      await api.givenAFitPiecePlaced();

      await api.pauseGame.execute();

      expect(api.sessions.active.view.phase, PhaseKind.paused);
      expect(api.sessions.active.view.boardHidden, isTrue);
    });

    test('should_refuse_undo_when_the_game_is_paused', () async {
      final api = ApplyMoveTestApi();
      await api.givenAFitGamePaused();

      final undone = api.undoMove.execute();

      expect(undone, isFalse);
    });

    test('should_refuse_redo_when_the_game_is_paused', () async {
      final api = ApplyMoveTestApi();
      await api.givenAFitGamePaused();

      final redone = api.redoMove.execute();

      expect(redone, isFalse);
    });

    test('should_show_the_board_without_counting_the_pause_when_a_fit_level_resumes', () async {
      final api = ApplyMoveTestApi();
      await api.givenAFitGamePaused();

      api.resumeGame.execute();

      expect(api.sessions.active.view.phase, PhaseKind.playing);
      expect(api.sessions.active.view.boardHidden, isFalse);
      expect(api.sessions.active.view.elapsedSeconds, 5);
    });

    test(
      'should_return_the_piece_to_the_tray_when_the_player_lifts_it',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenAFitGameResumed();

        await api.whenPlayerActs(PlayerIntent.lift([0, 0]));

        expect(api.sessions.active.view.tray.length, 2);
      },
    );

    test(
      'should_win_with_a_new_best_and_a_next_level_when_the_figure_is_covered',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenAFitLevelOnePieceFromWinning();

        final won = await api.whenPlayerWinsTheFitLevel();

        expect(won.isOver, isTrue);
        expect(won.end, GameEnd.won);
        expect(won.isNewBest, isTrue);
        expect(won.hasNextLevel, isTrue);
        expect(won.nextLevelId, 'hexa-fit-002');
        expect(won.stats['stars'], greaterThanOrEqualTo(1));
        expect(api.lastEffectKinds, contains('game-won'));
        api.thenBothListenersReceivedUpdates();
      },
    );

    test(
      'should_count_only_the_time_played_when_a_level_paused_once_is_won',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenAFitLevelOnePieceFromWinning();

        final won = await api.whenPlayerWinsTheFitLevel();

        expect(won.stats['seconds'], 8);
      },
    );

    test('should_refuse_undo_when_the_level_is_won', () async {
      final api = ApplyMoveTestApi();
      await api.givenAFitLevelWon();

      final undone = api.undoMove.execute();

      expect(undone, isFalse);
    });

    test(
      'should_answer_false_when_queried_about_fit_without_an_active_session',
      () {
        final api = ApplyMoveTestApi();

        final fits = api.canApplyMove.execute(PlayerIntent.drop(0, [0, 0]));

        expect(fits, isFalse);
      },
    );

    test(
      'should_answer_true_without_notifying_when_a_drop_fits_the_board',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenAFitLevelStarted();
        final updatesBefore = api.screenListener.updates.length;

        final fits = api.canApplyMove.execute(PlayerIntent.drop(0, [0, 0]));

        expect(fits, isTrue);
        expect(api.screenListener.updates.length, updatesBefore);
      },
    );

    test(
      'should_answer_false_when_the_gesture_or_target_is_not_valid',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenAFitPiecePlaced();

        final fits = api.canApplyMove.execute(PlayerIntent.drop(1, [0, 0]));

        expect(fits, isFalse);
      },
    );

    test(
      'should_answer_false_when_the_variant_ignores_the_queried_gesture',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenAFitLevelStarted();

        final fits = api.canApplyMove.execute(PlayerIntent.swipe(0));

        expect(fits, isFalse);
      },
    );

    test('should_refuse_redo_when_the_level_is_won', () async {
      final api = ApplyMoveTestApi();
      await api.givenAFitLevelWon();

      final redone = api.redoMove.execute();

      expect(redone, isFalse);
    });

    test(
      'should_open_the_next_level_when_the_player_plays_on_after_a_win',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenAFitLevelWon();

        final next = await api.playNextLevel.execute(api.screenListener);

        expect(next.isLocked, isFalse);
        expect(api.sessions.active.levelId, 'hexa-fit-002');
      },
    );

    test('should_open_no_session_when_the_fit_level_is_locked', () async {
      final api = ApplyMoveTestApi();

      final locked = await api.whenPlayerStarts(
        'hexa-fit',
        levelId: 'hexa-fit-002',
      );

      expect(locked.isLocked, isTrue);
      expect(() => locked.view, throwsStateError);
      expect(api.sessions.hasActive, isFalse);
    });

    test('should_take_the_piece_from_the_tray_when_it_is_dropped', () async {
      final api = ApplyMoveTestApi();
      await api.givenAFitLevelStarted();

      await api.whenPlayerActs(PlayerIntent.drop(0, [0, 0]));

      expect(api.sessions.active.view.tray.length, 1);
    });

    test(
      'should_give_back_every_piece_when_the_player_retries_a_fit_level',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenAFitPiecePlaced();

        final retried = await api.retryGame.execute(api.screenListener);

        expect(retried.isLocked, isFalse);
        expect(retried.view.tray.length, 2);
      },
    );

    test('should_keep_existing_best_when_replay_does_not_beat_it', () async {
      final api = ApplyMoveTestApi();
      await api.progress.save(
        ProgressOwner.guest(),
        ProgressMother.levelStars(
          'hexa-fit',
          'hexa-fit-001',
          3,
          moves: 2,
          seconds: 1,
        ),
      );
      await api.givenAFitLevelStarted();
      await api.whenPlayerActs(PlayerIntent.drop(0, [0, 0]));
      api.clock.advance(const Duration(seconds: 10));

      final replay = await api.whenPlayerWinsTheFitLevel();

      expect(replay.end, GameEnd.won);
      expect(replay.isNewBest, isFalse);
    });
  });

  group('Hexa Sort sessions and use cases', () {
    test('should_keep_playing_when_the_first_sort_stack_is_placed', () async {
      final api = ApplyMoveTestApi();
      await api.whenPlayerStarts('hexa-sort', levelId: 'hexa-sort-001');

      final first = await api.whenPlayerActs(PlayerIntent.tap([0, 0]));

      expect(first.isOver, isFalse);
    });

    test('should_refuse_undo_when_playing_hexa_sort', () async {
      final api = ApplyMoveTestApi();
      await api.givenASortStackPlaced();

      final undone = api.undoMove.execute();

      expect(undone, isFalse);
    });

    test('should_refuse_redo_when_playing_hexa_sort', () async {
      final api = ApplyMoveTestApi();
      await api.givenASortStackPlaced();

      final redone = api.redoMove.execute();

      expect(redone, isFalse);
    });

    test(
      'should_win_with_a_new_best_and_a_next_level_when_the_sort_goal_is_met',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenASortStackPlaced();

        final won = await api.whenPlayerCompletesTheSortGoal();

        expect(won.isOver, isTrue);
        expect(won.end, GameEnd.won);
        expect(won.isNewBest, isTrue);
        expect(won.nextLevelId, 'hexa-sort-002');
        expect(api.lastEffectKinds, contains('game-won'));
      },
    );

    test(
      'should_list_the_best_and_unlock_the_next_level_when_a_sort_level_is_won',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenASortLevelWon();

        final listed = await api.listLevels.execute('hexa-sort');

        expect(listed[0].hasBest, isTrue);
        expect(listed[1].unlocked, isTrue);
      },
    );

    test('should_earn_no_result_when_losing_a_hexa_sort_level', () async {
      final api = ApplyMoveTestApi();
      await api.progress.save(
        ProgressOwner.guest(),
        ProgressMother.levelStars('hexa-sort', 'hexa-sort-001', 3),
      );
      await api.whenPlayerStarts('hexa-sort', levelId: 'hexa-sort-002');

      final last = await api.whenPlayerFillsTheBoard();

      expect(last.isOver, isTrue);
      expect(last.end, GameEnd.lost);
      expect(last.isNewBest, isFalse);
      expect(last.stats, isEmpty);
      expect(
        await api.progress.hasBest(
          ProgressOwner.guest(),
          'hexa-sort',
          'hexa-sort-002',
        ),
        isFalse,
      );
    });
  });

  group('Hexa Lines sessions and use cases', () {
    test('should_reject_the_drop_when_the_lines_cell_is_occupied', () async {
      final api = ApplyMoveTestApi();
      await api.givenALinesPiecePlaced();

      await api.whenPlayerActs(PlayerIntent.drop(1, [-1, 0]));

      expect(api.screenListener.updates.last.rejection, isNotEmpty);
      expect(api.lastEffectKinds, contains('move-rejected'));
    });

    test('should_clear_the_line_when_a_piece_completes_it', () async {
      final api = ApplyMoveTestApi();
      await api.givenALinesLineOneCellShort();

      await api.whenPlayerCompletesTheLine();

      expect(api.lastEffectKinds, contains('lines-cleared'));
    });

    test('should_refuse_undo_when_playing_hexa_lines', () async {
      final api = ApplyMoveTestApi();
      await api.givenALinesLineCleared();

      final undone = api.undoMove.execute();

      expect(undone, isFalse);
    });

    test('should_save_the_game_and_close_the_session_when_the_player_leaves_hexa_lines', () async {
      final api = ApplyMoveTestApi();
      await api.givenALinesLineCleared();

      await api.leaveGame.execute();

      expect(api.sessions.hasActive, isFalse);
      expect(
        await api.savedGames.hasSaved(ProgressOwner.guest(), 'hexa-lines'),
        isTrue,
      );
    });

    test(
      'should_resume_the_saved_game_when_the_player_continues_hexa_lines',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenALinesGameLeft();

        final continued = await api.whenPlayerContinues('hexa-lines');

        expect(continued.isLocked, isFalse);
        expect(api.sessions.active.gameId, 'hexa-lines');
      },
    );

    test('should_save_the_game_when_hexa_lines_is_paused', () async {
      final api = ApplyMoveTestApi();
      await api.givenALinesPiecePlaced();

      await api.pauseGame.execute();

      expect(
        await api.savedGames.hasSaved(ProgressOwner.guest(), 'hexa-lines'),
        isTrue,
      );
    });

    test(
      'should_discard_saved_game_and_record_high_score_when_hexa_lines_ends',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenALinesGameOnePieceFromTheEndSaved();

        final ended = await api.whenPlayerEndsTheLinesGame();

        expect(ended.isOver, isTrue);
        expect(ended.end, GameEnd.lost);
        expect(ended.isNewBest, isTrue);
        expect(ended.stats['score'], greaterThan(0));
        expect(
          await api.savedGames.hasSaved(ProgressOwner.guest(), 'hexa-lines'),
          isFalse,
        );
      },
    );

    test('should_close_the_session_without_saving_when_the_player_leaves_after_game_over', () async {
      final api = ApplyMoveTestApi();
      await api.givenALinesGameOver();

      await api.leaveGame.execute();

      expect(api.sessions.hasActive, isFalse);
      expect(
        await api.savedGames.hasSaved(ProgressOwner.guest(), 'hexa-lines'),
        isFalse,
      );
    });

    test(
      'should_do_nothing_when_the_player_leaves_with_no_game_open',
      () async {
        final api = ApplyMoveTestApi();

        final leaving = api.leaveGame.execute();

        await expectLater(leaving, completes);
        expect(api.sessions.hasActive, isFalse);
      },
    );
  });

  group('Hexa Merge sessions and use cases', () {
    test('should_allow_undo_when_a_merge_swipe_moves_the_tiles', () async {
      final api = ApplyMoveTestApi();
      await api.whenPlayerStarts('hexa-merge');

      final swiped = await api.whenPlayerSwipesUntilTilesMove();

      expect(swiped, isTrue);
    });

    test('should_undo_the_swipe_when_the_player_undoes_once', () async {
      final api = ApplyMoveTestApi();
      await api.givenAMergeSwipeMade();

      final undone = api.undoMove.execute();

      expect(undone, isTrue);
    });

    test(
      'should_refuse_a_second_undo_when_hexa_merge_undoes_one_step',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenAMergeSwipeUndone();

        final undone = api.undoMove.execute();

        expect(undone, isFalse);
      },
    );

    test('should_refuse_redo_when_playing_hexa_merge', () async {
      final api = ApplyMoveTestApi();
      await api.givenAMergeSwipeUndone();

      final redone = api.redoMove.execute();

      expect(redone, isFalse);
    });

    test('should_save_the_game_when_hexa_merge_is_paused', () async {
      final api = ApplyMoveTestApi();
      await api.givenAMergeSwipeUndone();

      await api.pauseGame.execute();

      expect(
        await api.savedGames.hasSaved(ProgressOwner.guest(), 'hexa-merge'),
        isTrue,
      );
    });

    test(
      'should_resume_the_saved_game_when_the_player_continues_hexa_merge',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenAMergeGameSavedAndClosed();

        final resumed = await api.whenPlayerContinues('hexa-merge');

        expect(resumed.isLocked, isFalse);
      },
    );

    test(
      'should_record_a_new_best_and_discard_the_save_when_hexa_merge_ends',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenAMergeGameResumed();

        final last = await api.whenPlayerSwipesUntilTheGameEnds();

        expect(last.isOver, isTrue);
        expect(last.end, GameEnd.lost);
        expect(last.isNewBest, isTrue);
        expect(
          await api.savedGames.hasSaved(ProgressOwner.guest(), 'hexa-merge'),
          isFalse,
        );
      },
    );
  });

  group('ListLevels, Continue fallback, SessionManager and GameSession guards', () {
    test(
      'should_merge_bundled_and_downloaded_levels_when_listing_levels',
      () async {
        final api = ApplyMoveTestApi();
        api.levels.seedDownloaded('hexa-fit', [
          (
            header: ProgressMother.levelHeader(
              'hexa-fit',
              1,
              version: 2,
              difficulty: 4,
            ),
            document: 'fit-001',
          ),
        ]);

        final summaries = await api.listLevels.execute('hexa-fit');

        expect(summaries.length, 2);
        expect(summaries[0].levelId, 'hexa-fit-001');
        expect(summaries[0].number, 1);
        expect(summaries[0].difficulty, 4);
        expect(summaries[0].unlocked, isTrue);
        expect(summaries[0].hasBest, isFalse);
        expect(summaries[0].hasBest, isFalse);
        expect(summaries[1].unlocked, isFalse);
      },
    );

    test(
      'should_close_the_session_when_the_player_leaves_a_fit_level',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenAFitLevelStarted();

        await api.leaveGame.execute();

        expect(api.sessions.hasActive, isFalse);
      },
    );

    test(
      'should_restart_last_level_when_continuing_non_saveable_variant',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenPlayedAndLeft('hexa-fit', levelId: 'hexa-fit-001');

        final continued = await api.whenPlayerContinues('hexa-fit');

        expect(continued.isLocked, isFalse);
        expect(api.sessions.active.gameId, 'hexa-fit');
        expect(api.sessions.active.levelId, 'hexa-fit-001');
      },
    );

    test('should_refuse_to_give_the_active_session_when_no_game_is_open', () {
      final api = ApplyMoveTestApi();

      void act() => api.sessions.active;

      expect(act, throwsStateError);
    });

    test('should_resume_saved_sort_game_without_losing_saved_fit_game_when_switching_variants', () async {
      final api = ApplyMoveTestApi();
      await api.givenASortStackPlaced();
      await api.leaveGame.execute();
      await api.givenAFitLevelStarted();
      await api.whenPlayerActs(PlayerIntent.drop(0, [0, 0]));
      await api.leaveGame.execute();

      final resumedSort = await api.whenPlayerContinues('hexa-sort');

      expect(resumedSort.isLocked, isFalse);
      expect(resumedSort.gameId, 'hexa-sort');
      expect(resumedSort.levelId, 'hexa-sort-001');
      expect(
        await api.savedGames.hasSaved(ProgressOwner.guest(), 'hexa-fit'),
        isTrue,
      );
    });

    test(
      'should_mark_only_the_saved_level_when_listing_levels_with_a_save',
      () async {
        final api = ApplyMoveTestApi();
        await api.givenASortStackPlaced();
        await api.leaveGame.execute();

        final sortLevels = await api.listLevels.execute('hexa-sort');

        expect(sortLevels[0].hasSavedGame, isTrue);
        expect(sortLevels[1].hasSavedGame, isFalse);
      },
    );

    test(
      'should_discard_stale_save_and_start_level_when_saved_level_is_missing',
      () async {
        final api = ApplyMoveTestApi();
        await api.savedGames.save(ProgressOwner.guest(), (
          gameId: 'hexa-fit',
          levelId: 'hexa-fit-999',
          payload: 'stale',
        ));
        await api.savedGames.rememberLastPlayed(ProgressOwner.guest(), (
          gameId: 'hexa-fit',
          levelId: 'hexa-fit-001',
        ));

        final fallback = await api.whenPlayerContinues('hexa-fit');

        expect(fallback.isLocked, isFalse);
        expect(fallback.levelId, 'hexa-fit-001');
        expect(
          await api.savedGames.hasSaved(ProgressOwner.guest(), 'hexa-fit'),
          isFalse,
        );
      },
    );

    test('should_discard_the_save_and_start_its_level_again_when_the_saved_game_cannot_be_read', () async {
      final api = ApplyMoveTestApi();
      await api.savedGames.save(ProgressOwner.guest(), (
        gameId: 'hexa-sort',
        levelId: 'hexa-sort-001',
        payload: 'saved-before-the-tray-of-three',
      ));

      final started = await api.whenPlayerContinues('hexa-sort');

      expect(started.isLocked, isFalse);
      expect(started.levelId, 'hexa-sort-001');
      expect(
        await api.savedGames.hasSaved(ProgressOwner.guest(), 'hexa-sort'),
        isFalse,
      );
    });

    test(
      'should_open_the_first_level_when_the_saved_last_level_left_the_catalog',
      () async {
        final api = ApplyMoveTestApi();
        await api.savedGames.save(ProgressOwner.guest(), (
          gameId: 'hexa-fit',
          levelId: 'hexa-fit-999',
          payload: 'stale',
        ));
        await api.savedGames.rememberLastPlayed(ProgressOwner.guest(), (
          gameId: 'hexa-fit',
          levelId: 'hexa-fit-999',
        ));

        final fallback = await api.whenPlayerContinues('hexa-fit');

        expect(fallback.isLocked, isFalse);
        expect(fallback.levelId, 'hexa-fit-001');
      },
    );

    test('should_refuse_to_save_when_the_game_does_not_keep_saves', () {
      final fitSession = ApplyMoveTestApi().unsavedFitSession();

      void act() => fitSession.save();

      expect(fitSession.canBeSaved, isFalse);
      expect(act, throwsStateError);
    });

    test('should_refuse_to_save_when_the_codec_gives_an_empty_payload', () {
      final brokenSession = ApplyMoveTestApi().mergeSessionWithAnEmptyCodec();

      void act() => brokenSession.save();

      expect(
        act,
        throwsA(
          isA<InvalidValueError>().having(
            (e) => e.check,
            'check',
            'saved-game-payload',
          ),
        ),
      );
    });
  });
}
