import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/fake_clock.dart';
import '../../support/level_mother.dart';

/// A game of the default Fit level: the figure (0,0) (1,0) (2,0) (0,1) and
/// two horizontal dominoes. Piece 0 at (1,0) and piece 1 turned one step at
/// (0,0) cover it.
class _FitGame {
  _FitGame() {
    final assembled = const GameAssembler().newGame(
      HexaFitFactory(LevelMother.fitLevel(parMoves: 3, parSeconds: 30), clock),
    );
    engine = assembled.engine;
    capabilities = assembled.capabilities;
    progress = assembled.progressModel;
  }

  final FakeClock clock = FakeClock();
  late final HexaFitEngine engine;
  late final CapabilitySet capabilities;
  late final IProgressModel progress;
  String rejection = '';

  bool place(int piece, int q, int r) =>
      _submit(PlaceFitPiece(piece, LevelMother.at(q, r)));

  bool remove(int piece) => _submit(RemoveFitPiece(piece));

  bool rotate(int piece, int steps) => _submit(RotateFitPiece(piece, steps));

  bool _submit(FitMove move) {
    final listener = _Rejections();
    engine.addListener(listener);
    final accepted = engine.submit(move);
    engine.removeListener(listener);
    rejection = listener.reason;
    return accepted;
  }

  void solve() {
    place(0, 1, 0);
    rotate(1, 1);
    place(1, 0, 0);
  }
}

class _Rejections implements IStateListener<FitState> {
  String reason = '';

  @override
  void onStateChanged(StateChange<FitState> change) {
    reason = change.rejection;
  }
}

void main() {
  group('HexaFitRules', () {
    test('should_win_when_the_pieces_cover_the_figure', () {
      final game = _FitGame();

      game.solve();

      expect(game.engine.state.isCovered, isTrue);
      expect(game.engine.phase, PhaseKind.won);
      expect(game.engine.outcome.end, GameEnd.won);
      expect(game.engine.outcome.stat('moves'), 3);
    });

    test(
      'should_count_moves_through_undo_and_redo_when_the_player_rewinds',
      () {
        final game = _FitGame();

        game.place(0, 1, 0);
        game.rotate(1, 1);
        final undone = game.capabilities.undo();
        final redone = game.capabilities.redo();
        game.remove(0);

        expect(undone, isTrue);
        expect(redone, isTrue);
        expect(game.engine.state.moves, 3);
        expect(game.engine.state.isPlaced(0), isFalse);
        expect(game.engine.state.freePieces.last.cells, {
          LevelMother.at(0, 0),
          LevelMother.at(0, 1),
        });
      },
    );

    test('should_add_one_move_per_step_when_a_piece_turns', () {
      final game = _FitGame();

      game.rotate(0, 3);

      expect(game.engine.state.moves, 3);
    });

    test('should_refuse_the_placement_when_the_piece_overlaps_or_leaves_the_figure', () {
      final game = _FitGame()..place(0, 0, 0);

      final overlaps = game.place(1, 1, 0);
      final reasonOverlap = game.rejection;
      final leaves = game.place(1, 2, 0);

      expect(overlaps, isFalse);
      expect(reasonOverlap, 'hexa-fit-cannot-place');
      expect(leaves, isFalse);
      expect(game.engine.state.moves, 1);
    });

    test('should_refuse_to_turn_a_piece_when_it_is_on_the_board', () {
      final game = _FitGame()..place(0, 0, 0);

      final turned = game.rotate(0, 1);

      expect(turned, isFalse);
      expect(game.rejection, 'hexa-fit-rotate-off-board');
    });

    test('should_refuse_to_remove_a_piece_when_it_is_not_on_the_board', () {
      final game = _FitGame();

      final removed = game.remove(1);

      expect(removed, isFalse);
      expect(game.rejection, 'hexa-fit-not-placed');
    });

    test(
      'should_bring_back_the_board_and_keep_the_moves_when_the_player_undoes',
      () {
        final game = _FitGame()..place(0, 1, 0);

        final undone = game.capabilities.undo();

        expect(undone, isTrue);
        expect(game.engine.state.isPlaced(0), isFalse);
        expect(game.engine.state.board.emptyCoordinates, hasLength(4));
        expect(game.engine.state.moves, 1);
        expect(game.capabilities.canRedo, isTrue);
      },
    );

    test('should_refuse_a_rotation_of_zero_steps_when_the_move_is_built', () {
      expect(
        () => RotateFitPiece(0, 0),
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

  group('time', () {
    test('should_count_from_the_first_move_and_skip_the_pause_when_the_level_is_solved', () {
      final game = _FitGame();
      game.clock.advance(const Duration(seconds: 50));

      game.place(0, 1, 0);
      game.clock.advance(const Duration(seconds: 20));
      game.engine.pause();
      game.clock.advance(const Duration(seconds: 30));
      game.engine.resume();
      game.clock.advance(const Duration(milliseconds: 4700));
      game.rotate(1, 1);
      game.place(1, 0, 0);
      game.clock.advance(const Duration(seconds: 99));

      expect(game.capabilities.isTimed, isTrue);
      expect(game.capabilities.hidesBoardWhilePaused, isTrue);
      expect(game.capabilities.elapsedSeconds, 24);
    });
  });

  group('FitLevelProgress', () {
    final level = LevelMother.fitLevel(parMoves: 3, parSeconds: 30);
    final progress = FitLevelProgress(level);
    final at = DateTime.utc(2026, 12, 3);

    test('should_give_the_stars_of_the_level_when_the_figure_is_covered', () {
      final outcome = GameOutcome(GameEnd.won, {'moves': 3}).withSeconds(31);

      final result = progress.resultOf(outcome, at);

      expect(progress.earnsResult(outcome), isTrue);
      expect(result.stats, {'stars': 2, 'moves': 3, 'seconds': 31});
    });

    test('should_earn_nothing_when_the_figure_is_not_covered', () {
      final outcome = GameOutcome(GameEnd.ongoing, {'moves': 3});

      expect(progress.earnsResult(outcome), isFalse);
    });

    test('should_rank_stars_then_moves_then_seconds_then_date_when_two_results_are_compared', () {
      GameResult result(int stars, int moves, int seconds, int day) => (
        stats: {'stars': stars, 'moves': moves, 'seconds': seconds},
        achievedAt: DateTime.utc(2026, 12, day),
      );

      expect(
        progress.isBetter(result(3, 9, 99, 5), result(2, 3, 10, 1)),
        isTrue,
      );
      expect(
        progress.isBetter(result(3, 3, 99, 5), result(3, 4, 10, 1)),
        isTrue,
      );
      expect(
        progress.isBetter(result(3, 3, 80, 5), result(3, 3, 95, 1)),
        isTrue,
      );
      expect(
        progress.isBetter(result(3, 3, 80, 1), result(3, 3, 80, 5)),
        isTrue,
      );
      expect(
        progress.isBetter(result(3, 3, 80, 5), result(3, 3, 80, 1)),
        isFalse,
      );
    });

    test('should_refuse_a_result_when_its_date_is_not_utc', () {
      final outcome = GameOutcome(GameEnd.won, {'moves': 3});

      expect(
        () => progress.resultOf(outcome, DateTime(2026, 12, 3)),
        throwsA(isA<InvalidValueError>()),
      );
    });
  });

  group('FitState.restore and HexaFitFactory.resumed', () {
    test(
      'should_resume_with_elapsed_time_and_undo_redo_history_when_restored',
      () {
        final level = LevelMother.fitLevel(parMoves: 5, parSeconds: 60);
        final clock = FakeClock();
        final originalFactory = HexaFitFactory(level, clock);
        final original = const GameAssembler().newGame(originalFactory);
        original.engine.submit(PlaceFitPiece(0, LevelMother.at(1, 0)));
        clock.advance(const Duration(seconds: 12));
        original.engine.submit(RotateFitPiece(1, 1));
        original.capabilities.undo();
        final savedState = original.engine.state;
        final savedSeconds = originalFactory.elapsedSeconds;
        final savedPast = originalFactory.pastSnapshots;
        final savedFuture = originalFactory.futureSnapshots;

        final resumedClock = FakeClock();
        final resumedFactory = HexaFitFactory.resumed(
          level,
          resumedClock,
          elapsedSeconds: savedSeconds,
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
          LevelMother.at(0, 0),
          LevelMother.at(0, 1),
        });
        expect(resumed.capabilities.undo(), isTrue);
        expect(resumed.capabilities.undo(), isTrue);
        expect(resumed.engine.state.placements, isEmpty);
      },
    );

    test(
      'should_refuse_invalid_fit_restore_arguments_when_invariants_fail',
      () {
        final level = LevelMother.fitLevel();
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
            99: LevelMother.at(0, 0),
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
          () => FitState.restore(board, state.pieces, {
            0: LevelMother.at(1, 0),
          }, 1),
          throwsA(
            isA<InvalidValueError>().having(
              (e) => e.check,
              'check',
              'fit-board',
            ),
          ),
        );
        expect(
          () => HexaFitFactory.resumed(level, FakeClock(), elapsedSeconds: -1),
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
  });
}
