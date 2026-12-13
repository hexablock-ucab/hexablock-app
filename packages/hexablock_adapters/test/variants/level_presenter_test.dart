import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/level_file_mother.dart';
import '../support/other_level_presenter.dart';
import '../support/random_mother.dart';

/// The modules of the variants with levels show their games with whatever
/// presenter they receive (C-20, NFR-04).
void main() {
  test('should_show_the_sort_level_with_another_presenter_when_given_one', () {
    final presenter = OtherLevelPresenter<SortLevel, SortMove, SortState>(
      (level) => 'goal ${level.goal}',
    );
    final module = HexaSortModule(
      LevelFileMother.sortMapper(),
      RandomMother.seeded(),
      const SortScoringPolicy(),
      const CascadeTransferRule(),
      presenter,
    );
    final document = LevelFileMother.bundled(
      'hexa-sort',
    )['hexa-sort-001.json']!;
    final goal = LevelFileMother.sortMapper().toLevel(document).goal;

    final session = module.startSession(document, 1);

    expect(session.view.hintKeys, ['goal $goal']);
    expect(session.view.levelNumber, 1);
  });

  test('should_show_the_fit_level_with_another_presenter_when_given_one', () {
    final presenter = OtherLevelPresenter<FitLevel, FitMove, FitState>(
      (level) => 'par ${level.parMoves}',
    );
    final module = HexaFitModule(
      LevelFileMother.fitMapper(),
      _StillClock(),
      presenter,
    );
    final document = LevelFileMother.bundled('hexa-fit')['hexa-fit-001.json']!;
    final par = LevelFileMother.fitMapper().toLevel(document).parMoves;

    final session = module.startSession(document, 1);

    expect(session.view.hintKeys, ['par $par']);
    expect(session.view.levelNumber, 1);
  });
}

class _StillClock implements IClock {
  @override
  DateTime get now => DateTime.utc(2026, 12, 12);
}
