import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/game_engine_test_api.dart';
import '../support/game_mother.dart';

void main() {
  group('the phases of a game (S6)', () {
    test(
      'should_follow_the_phase_table_when_each_phase_receives_each_transition',
      () {
        final playing = GameMother.playing();
        final phases = [
          playing,
          playing.paused(),
          playing.ended(GameEnd.won),
          playing.ended(GameEnd.lost),
        ];

        final table = {
          for (final phase in phases)
            phase.kind: [
              phase.acceptsMoves,
              phase.isOver,
              phase.paused().kind,
              phase.resumed().kind,
              phase.ended(GameEnd.ongoing).kind,
              phase.ended(GameEnd.won).kind,
              phase.ended(GameEnd.lost).kind,
            ],
        };

        expect(table, {
          PhaseKind.playing: [
            true,
            false,
            PhaseKind.paused,
            PhaseKind.playing,
            PhaseKind.playing,
            PhaseKind.won,
            PhaseKind.lost,
          ],
          PhaseKind.paused: [
            false,
            false,
            PhaseKind.paused,
            PhaseKind.playing,
            PhaseKind.paused,
            PhaseKind.paused,
            PhaseKind.paused,
          ],
          PhaseKind.won: [
            false,
            true,
            PhaseKind.won,
            PhaseKind.won,
            PhaseKind.won,
            PhaseKind.won,
            PhaseKind.won,
          ],
          PhaseKind.lost: [
            false,
            true,
            PhaseKind.lost,
            PhaseKind.lost,
            PhaseKind.lost,
            PhaseKind.lost,
            PhaseKind.lost,
          ],
        });
      },
    );

    test(
      'should_notify_each_pause_and_resume_once_when_both_are_asked_twice',
      () {
        final game = GameEngineTestApi.newGame()
            .givenPaused()
            .givenPaused()
            .givenResumed();

        game.whenResuming();

        expect(game.thenPhase, PhaseKind.playing);
        expect(game.thenChanges.map((c) => c.cause), [
          ChangeCause.paused,
          ChangeCause.resumed,
        ]);
        expect(game.thenChanges.map((c) => c.phase), [
          PhaseKind.paused,
          PhaseKind.playing,
        ]);
      },
    );

    test(
      'should_stay_won_without_notifying_when_a_won_game_is_paused_or_resumed',
      () {
        final game = GameEngineTestApi.newGame(target: 2).givenPlacedAt([
          [0, -1],
          [1, -1],
        ]).givenPaused();

        game.whenResuming();

        expect(game.thenPhase, PhaseKind.won);
        expect(game.thenChanges, hasLength(2));
        expect(game.thenLastChange.phase, PhaseKind.won);
      },
    );
  });
}
