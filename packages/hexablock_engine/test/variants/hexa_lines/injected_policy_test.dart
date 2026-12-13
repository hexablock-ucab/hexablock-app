import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../../support/board_mother.dart';
import '../../support/fake_random_source.dart';
import '../../support/lines_mother.dart';

// The scoring of a variant is chosen outside its factory (NFR-01, §3.1).
void main() {
  test('should_score_with_the_injected_policy_when_one_is_given', () {
    final factory = HexaLinesFactory(
      LinesMother.catalog(),
      7,
      FakeRandomSource(),
      BoardMother.hex(),
      4,
      const _OneThousandPerMove(),
      LineClearRule<TileColor>(),
    );
    final engine = const GameAssembler().newGame(factory).engine;

    engine.submit(
      engine.state.board.coordinates
          .map((at) => (slot: 0, at: at))
          .firstWhere(engine.accepts),
    );

    expect(engine.state.score, 1000);
  });
}

class _OneThousandPerMove implements IScoringPolicy<LinesState> {
  const _OneThousandPerMove();

  @override
  int pointsFor(LinesState after) => 1000;
}
