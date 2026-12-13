import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

/// Testing API of the level selector (AGENTS.md §5).
class LevelSelectTestApi implements IListLevelsUseCase {
  List<LevelSummary> _catalog = const [];
  late final LevelSelectViewModel _viewModel = LevelSelectViewModel(this);

  /// Five levels: the first [completed] ones have two stars, the first
  /// [unlocked] ones can be played and [saved] has a game in progress.
  void givenLevels({
    required int completed,
    required int unlocked,
    int saved = 0,
  }) => _catalog = [
    for (var n = 1; n <= 5; n++)
      LevelSummary(
        'level-$n',
        n,
        1,
        n <= unlocked,
        n <= completed,
        n <= completed ? const {'stars': 2} : const {},
        n == saved,
      ),
  ];

  Future<void> whenTheLevelsAreLoaded() => _viewModel.load('hexa-fit');

  void whenThePlayerSelects(int number) => _viewModel.select(number);

  void thenTheSelectedLevelIs(int number) =>
      expect(_viewModel.selectedLevel?.number, number);

  void thenTheTotalsAre({required int completed, required int stars}) {
    expect(_viewModel.completedCount, completed);
    expect(_viewModel.earnedStars, stars);
  }

  @override
  Future<List<LevelSummary>> execute(String gameId) async => _catalog;
}
