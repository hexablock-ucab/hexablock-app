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

    test('should_play_undo_redo_pause_resume_and_win_when_playing_hexa_fit', () async {
      final api = ApplyMoveTestApi();

      final start = await api.whenPlayerStarts(
        'hexa-fit',
        levelId: 'hexa-fit-001',
      );
      expect(start.isLocked, isFalse);
      expect(start.view.canUndo, isFalse);
      expect(start.view.canRedo, isFalse);

      // Unknown gesture is ignored.
      final ignored = await api.whenPlayerActs(PlayerIntent.swipe(0));
      expect(ignored.isOver, isFalse);

      // Rotate, drop, undo, redo, lift, drop again.
      await api.whenPlayerActs(PlayerIntent.rotate(0));
      expect(api.sessions.active.view.canUndo, isTrue);
      expect(api.undoMove.execute(), isTrue);
      expect(api.sessions.active.view.canRedo, isTrue);
      expect(api.redoMove.execute(), isTrue);
      expect(api.undoMove.execute(), isTrue);

      await api.whenPlayerActs(PlayerIntent.drop(0, [0, 0]));
      api.clock.advance(const Duration(seconds: 5));

      // Pause hides the board (FIT-6) and blocks undo/redo.
      await api.pauseGame.execute();
      expect(api.sessions.active.view.phase, PhaseKind.paused);
      expect(api.sessions.active.view.boardHidden, isTrue);
      expect(api.undoMove.execute(), isFalse);
      expect(api.redoMove.execute(), isFalse);
      api.clock.advance(const Duration(seconds: 10));

      // Resume restores board visibility and stopwatch without counting pause.
      api.resumeGame.execute();
      expect(api.sessions.active.view.phase, PhaseKind.playing);
      expect(api.sessions.active.view.boardHidden, isFalse);
      expect(api.sessions.active.view.elapsedSeconds, 5);

      // Lift then place back, then finish level.
      await api.whenPlayerActs(PlayerIntent.lift([0, 0]));
      await api.whenPlayerActs(PlayerIntent.drop(0, [0, 0]));
      api.clock.advance(const Duration(seconds: 3));
      final won = await api.whenPlayerActs(PlayerIntent.drop(1, [0, 1]));

      expect(won.isOver, isTrue);
      expect(won.end, GameEnd.won);
      expect(won.isNewBest, isTrue);
      expect(won.hasNextLevel, isTrue);
      expect(won.nextLevelId, 'hexa-fit-002');
      expect(won.stats['seconds'], 8);
      expect(won.stats['stars'], greaterThanOrEqualTo(1));
      expect(api.undoMove.execute(), isFalse);
      expect(api.redoMove.execute(), isFalse);
      expect(
        api.screenListener.updates.last.effects.map((e) => e.kind),
        contains('game-won'),
      );
      api.thenBothListenersReceivedUpdates();

      // Advance to level 2 via PlayNextLevelUseCase.
      final next = await api.playNextLevel.execute(api.screenListener);
      expect(next.isLocked, isFalse);
      expect(api.sessions.active.levelId, 'hexa-fit-002');
    });

    test(
      'should_refuse_locked_level_and_reset_on_retry_when_playing_hexa_fit',
      () async {
        final api = ApplyMoveTestApi();

        final locked = await api.whenPlayerStarts(
          'hexa-fit',
          levelId: 'hexa-fit-002',
        );
        expect(locked.isLocked, isTrue);
        expect(() => locked.view, throwsStateError);
        expect(api.sessions.hasActive, isFalse);

        await api.whenPlayerStarts('hexa-fit', levelId: 'hexa-fit-001');
        await api.whenPlayerActs(PlayerIntent.drop(0, [0, 0]));
        expect(api.sessions.active.view.tray.length, 1);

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

      await api.whenPlayerStarts('hexa-fit', levelId: 'hexa-fit-001');
      await api.whenPlayerActs(PlayerIntent.drop(0, [0, 0]));
      api.clock.advance(const Duration(seconds: 10));
      final replay = await api.whenPlayerActs(PlayerIntent.drop(1, [0, 1]));

      expect(replay.end, GameEnd.won);
      expect(replay.isNewBest, isFalse);
    });
  });

  group('Hexa Sort sessions and use cases', () {
    test('should_emit_effects_unlock_next_level_and_refuse_undo_when_winning_hexa_sort', () async {
      final api = ApplyMoveTestApi();
      await api.whenPlayerStarts('hexa-sort', levelId: 'hexa-sort-001');

      final first = await api.whenPlayerActs(PlayerIntent.tap([0, 0]));
      expect(first.isOver, isFalse);
      expect(api.undoMove.execute(), isFalse);
      expect(api.redoMove.execute(), isFalse);

      final won = await api.whenPlayerActs(PlayerIntent.tap([1, 0]));

      expect(won.isOver, isTrue);
      expect(won.end, GameEnd.won);
      expect(won.isNewBest, isTrue);
      expect(won.nextLevelId, 'hexa-sort-002');
      expect(
        api.screenListener.updates.last.effects.map((e) => e.kind),
        contains('game-won'),
      );
      final listed = await api.listLevels.execute('hexa-sort');
      expect(listed[0].hasBest, isTrue);
      expect(listed[1].unlocked, isTrue);
    });

    test('should_earn_no_result_when_losing_a_hexa_sort_level', () async {
      final api = ApplyMoveTestApi();
      await api.progress.save(
        ProgressOwner.guest(),
        ProgressMother.levelStars('hexa-sort', 'hexa-sort-001', 3),
      );
      await api.whenPlayerStarts('hexa-sort', levelId: 'hexa-sort-002');

      final cells = api.sessions.active.view.board.cells;
      late MoveResult last;
      for (final cell in cells) {
        last = await api.whenPlayerActs(PlayerIntent.tap(cell.position));
        if (last.isOver) {
          break;
        }
      }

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
    test('should_clear_line_reject_occupied_save_and_continue_when_playing_hexa_lines', () async {
      final api = ApplyMoveTestApi();
      await api.whenPlayerStarts('hexa-lines');

      await api.whenPlayerActs(PlayerIntent.drop(0, [-1, 0]));
      // Rejected drop on occupied cell emits rejection and effect.
      await api.whenPlayerActs(PlayerIntent.drop(1, [-1, 0]));
      expect(api.screenListener.updates.last.rejection, isNotEmpty);
      expect(
        api.screenListener.updates.last.effects.map((e) => e.kind),
        contains('move-rejected'),
      );

      await api.whenPlayerActs(PlayerIntent.drop(1, [0, 0]));
      await api.whenPlayerActs(PlayerIntent.drop(2, [1, 0]));
      expect(
        api.screenListener.updates.last.effects.map((e) => e.kind),
        contains('lines-cleared'),
      );
      expect(api.undoMove.execute(), isFalse);

      // Leave saves the game in progress and closes session.
      await api.leaveGame.execute();
      expect(api.sessions.hasActive, isFalse);
      expect(await api.savedGames.hasSaved('hexa-lines'), isTrue);

      // Continue restores the saved game.
      final continued = await api.continueGame.execute(api.screenListener);
      expect(continued.isLocked, isFalse);
      expect(api.sessions.active.gameId, 'hexa-lines');
    });

    test(
      'should_discard_saved_game_and_record_high_score_when_hexa_lines_ends',
      () async {
        final api = ApplyMoveTestApi();
        (api.registry.moduleFor(
          'hexa-lines',
        ) as LinesTestModule).forceQuickLoss = true;
        await api.whenPlayerStarts('hexa-lines');
        await api.pauseGame.execute();
        expect(await api.savedGames.hasSaved('hexa-lines'), isTrue);
        api.resumeGame.execute();

        final ended = await api.whenPlayerActs(PlayerIntent.drop(0, [0, 0]));

        expect(ended.isOver, isTrue);
        expect(ended.end, GameEnd.lost);
        expect(ended.isNewBest, isTrue);
        expect(ended.stats['score'], greaterThan(0));
        expect(await api.savedGames.hasSaved('hexa-lines'), isFalse);

        // Leaving after game over keeps saved games empty and closes session.
        await api.leaveGame.execute();
        expect(api.sessions.hasActive, isFalse);
        // Leaving when no session is active is a no-op.
        await api.leaveGame.execute();
      },
    );
  });

  group('Hexa Merge sessions and use cases', () {
    test(
      'should_swipe_undo_once_refuse_redo_save_and_end_when_playing_hexa_merge',
      () async {
        final api = ApplyMoveTestApi();
        await api.whenPlayerStarts('hexa-merge');

        // Find a valid swipe direction.
        var swiped = false;
        for (var dir = 0; dir < 6 && !swiped; dir++) {
          await api.whenPlayerActs(PlayerIntent.swipe(dir));
          swiped = api.sessions.active.view.canUndo;
        }
        expect(swiped, isTrue);

        // Single-step undo works once; second undo and redo return false.
        expect(api.undoMove.execute(), isTrue);
        expect(api.undoMove.execute(), isFalse);
        expect(api.redoMove.execute(), isFalse);

        // Pause saves the game; continue resumes it.
        await api.pauseGame.execute();
        expect(await api.savedGames.hasSaved('hexa-merge'), isTrue);
        api.sessions.close();
        final resumed = await api.continueGame.execute(api.screenListener);
        expect(resumed.isLocked, isFalse);

        // Play until game over on the 7-cell board.
        var last = MoveResult.ongoing();
        for (var step = 0; step < 80 && !last.isOver; step++) {
          last = await api.whenPlayerActs(PlayerIntent.swipe(step % 6));
        }

        expect(last.isOver, isTrue);
        expect(last.end, GameEnd.lost);
        expect(last.isNewBest, isTrue);
        expect(await api.savedGames.hasSaved('hexa-merge'), isFalse);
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
        expect(summaries[0].best, isEmpty);
        expect(summaries[1].unlocked, isFalse);
      },
    );

    test(
      'should_save_and_resume_each_variant_independently_when_switching_games',
      () async {
        final api = ApplyMoveTestApi();
        await expectLater(
          () => api.continueGame.execute(api.screenListener),
          throwsStateError,
        );
        await expectLater(
          () => api.continueGame.execute(api.screenListener, 'hexa-sort'),
          throwsStateError,
        );

        await api.whenPlayerStarts('hexa-sort', levelId: 'hexa-sort-001');
        await api.whenPlayerActs(PlayerIntent.tap([0, 0]));
        await api.leaveGame.execute();

        await api.whenPlayerStarts('hexa-fit', levelId: 'hexa-fit-001');
        await api.whenPlayerActs(PlayerIntent.drop(0, [0, 0]));
        await api.leaveGame.execute();

        final sortLevels = await api.listLevels.execute('hexa-sort');
        expect(sortLevels[0].hasSavedGame, isTrue);
        expect(sortLevels[1].hasSavedGame, isFalse);

        final resumedSort = await api.continueGame.execute(
          api.screenListener,
          'hexa-sort',
        );
        expect(resumedSort.isLocked, isFalse);
        expect(resumedSort.gameId, 'hexa-sort');
        expect(resumedSort.levelId, 'hexa-sort-001');
        expect(api.sessions.active.gameId, 'hexa-sort');
        expect(api.sessions.active.levelId, 'hexa-sort-001');
        await api.leaveGame.execute();

        final resumedFit = await api.continueGame.execute(
          api.screenListener,
          'hexa-fit',
        );
        expect(resumedFit.gameId, 'hexa-fit');
        expect(resumedFit.levelId, 'hexa-fit-001');
        expect(api.sessions.active.view.tray.length, 1);
      },
    );

    test('should_fallback_or_throw_when_saved_level_is_missing_or_variant_not_saveable', () async {
      final api = ApplyMoveTestApi();
      await api.savedGames.save((
        gameId: 'hexa-fit',
        levelId: 'hexa-fit-999',
        payload: 'stale',
      ));
      await api.savedGames.rememberLastPlayed((
        gameId: 'hexa-fit',
        levelId: 'hexa-fit-001',
      ));

      final fallback = await api.continueGame.execute(api.screenListener);
      expect(fallback.isLocked, isFalse);
      expect(fallback.levelId, 'hexa-fit-001');
      expect(await api.savedGames.hasSaved('hexa-fit'), isFalse);

      await api.savedGames.save((
        gameId: 'hexa-fit',
        levelId: 'hexa-fit-999',
        payload: 'stale',
      ));
      await expectLater(
        () => api.continueGame.execute(api.screenListener, 'hexa-fit'),
        throwsStateError,
      );
      expect(await api.savedGames.hasSaved('hexa-fit'), isFalse);
    });

    test(
      'should_restart_last_level_when_continuing_without_a_saved_game',
      () async {
        final api = ApplyMoveTestApi();
        await api.savedGames.rememberLastPlayed((
          gameId: 'hexa-fit',
          levelId: 'hexa-fit-001',
        ));

        final continued = await api.continueGame.execute(api.screenListener);
        expect(continued.isLocked, isFalse);
        expect(continued.gameId, 'hexa-fit');
        expect(continued.levelId, 'hexa-fit-001');
      },
    );

    test('should_throw_when_reading_inactive_session_or_saving_without_valid_codec', () {
      final manager = SessionManager();
      expect(() => manager.active, throwsStateError);

      final unsavedFit = FitTestModule(
        FakeClock(),
        savesGames: false,
      ).startSession('fit-001', 1);
      expect(unsavedFit.canBeSaved, isFalse);
      expect(unsavedFit.save, throwsStateError);

      final assembled = const GameAssembler().newGame(
        HexaMergeFactory(1, TestRandomSource(1), HexTopology(), 1),
      );
      final brokenSession = GameSession<NumberTile, MergeMove, MergeState>(
        'hexa-merge',
        '',
        assembled.engine,
        assembled.capabilities,
        assembled.progressModel,
        _EmptyMergePresenter(),
        EmptyPayloadCodec(),
      );
      expect(
        brokenSession.save,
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

class _EmptyMergePresenter implements IVariantPresenter<MergeMove, MergeState> {
  @override
  bool understands(PlayerIntent intent) => false;

  @override
  MergeMove toMove(PlayerIntent intent, MergeState state) => (direction: 0);

  @override
  SessionView present(MergeState state, PhaseKind phase) => SessionView(
    BoardView(const []),
    const [],
    const [],
    phase,
    false,
    false,
    false,
    0,
  );
}
