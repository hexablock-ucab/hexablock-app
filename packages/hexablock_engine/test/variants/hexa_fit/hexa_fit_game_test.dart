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

  bool relocate(int piece, int q, int r) =>
      _submit(RelocateFitPiece(piece, LevelMother.at(q, r)));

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

    test('should_turn_counter_clockwise_and_add_one_move_when_rotation_step_is_negative', () {
      final game = _FitGame();

      final turned = game.rotate(0, -1);

      expect(turned, isTrue);
      expect(game.engine.state.moves, 1);
      expect(game.engine.state.pieces, hasLength(2));
      expect(game.engine.state.freePieces.first.cells, {
        LevelMother.at(0, 0),
        LevelMother.at(1, -1),
      });
    });

    test('should_relocate_a_placed_piece_in_one_move_and_undo_in_one_step_when_another_spot_is_free', () {
      final level = LevelMother.fitLevel(
        pieces: const [
          [
            [0, 0],
            [1, 0],
          ],
          [
            [0, 0],
          ],
          [
            [0, 0],
          ],
        ],
        parMoves: 4,
      );
      final assembled = const GameAssembler().newGame(
        HexaFitFactory(level, FakeClock()),
      );
      final engine = assembled.engine;
      final capabilities = assembled.capabilities;
      engine.submit(PlaceFitPiece(0, LevelMother.at(0, 0)));
      engine.submit(PlaceFitPiece(1, LevelMother.at(0, 1)));

      final relocated = engine.submit(
        RelocateFitPiece(0, LevelMother.at(1, 0)),
      );
      final movesAfterRelocate = engine.state.moves;
      final boardAfterRelocate = engine.state.board;
      final undone = capabilities.undo();
      final boardAfterUndo = engine.state.board;
      final redone = capabilities.redo();

      expect(relocated, isTrue);
      expect(movesAfterRelocate, 3);
      expect(boardAfterRelocate.isEmptyAt(LevelMother.at(0, 0)), isTrue);
      expect(boardAfterRelocate.cellAt(LevelMother.at(1, 0)), 0);
      expect(boardAfterRelocate.cellAt(LevelMother.at(2, 0)), 0);
      expect(boardAfterRelocate.cellAt(LevelMother.at(0, 1)), 1);
      expect(undone, isTrue);
      expect(boardAfterUndo.cellAt(LevelMother.at(0, 0)), 0);
      expect(boardAfterUndo.cellAt(LevelMother.at(1, 0)), 0);
      expect(boardAfterUndo.isEmptyAt(LevelMother.at(2, 0)), isTrue);
      expect(boardAfterUndo.cellAt(LevelMother.at(0, 1)), 1);
      expect(redone, isTrue);
      expect(engine.state.board.cellAt(LevelMother.at(2, 0)), 0);
      expect(engine.state.moves, 3);
    });

    test('should_refuse_to_relocate_when_target_is_same_origin_or_blocked_or_piece_is_free', () {
      final game = _FitGame()..place(0, 0, 0);

      final sameSpot = game.relocate(0, 0, 0);
      final offFigure = game.relocate(0, 2, 0);
      final freePiece = game.relocate(1, 1, 0);

      expect(sameSpot, isFalse);
      expect(offFigure, isFalse);
      expect(freePiece, isFalse);
      expect(game.rejection, 'hexa-fit-cannot-place');
      expect(game.engine.state.moves, 1);
      expect(game.engine.state.board.cellAt(LevelMother.at(0, 0)), 0);
      expect(game.engine.state.board.cellAt(LevelMother.at(1, 0)), 0);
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
}
