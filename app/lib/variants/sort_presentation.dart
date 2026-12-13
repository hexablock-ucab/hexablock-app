import '../game/level_tile_look.dart';
import '../leaderboard/game_miniature.dart';
import '../rendering/onix/tile_look.dart';
import 'sample_board.dart';
import 'variant_presentation.dart';

/// How the screens show Hexa Sort.
VariantPresentation sortPresentation() => VariantPresentation(
  howTo: const (
    gameId: 'hexa-sort',
    nameKey: 'gameSort',
    sections: [
      (
        headingKey: 'howToGoal',
        textKey: 'howToSortStep1',
        levelTextKey: 'howToSortGoalOfLevel',
        levelFigures: {'goal': 'hudBlocks'},
      ),
      (
        headingKey: 'howToControls',
        textKey: 'howToSortStep2',
        levelTextKey: '',
        levelFigures: {},
      ),
      (
        headingKey: 'howToEnd',
        textKey: 'howToSortStep3',
        levelTextKey: '',
        levelFigures: {},
      ),
    ],
    stopsClock: false,
  ),
  preview: sampleBoard(
    1,
    {
      (0, -1): ['cyan', 'cyan', 'cyan', 'red', 'red'],
      (1, -1): ['yellow', 'yellow', 'yellow', 'yellow'],
      (-1, 0): ['green', 'violet', 'violet'],
      (1, 0): ['orange', 'orange', 'orange', 'orange', 'orange', 'orange'],
      (0, 1): ['red', 'cyan', 'cyan'],
    },
    label: (tiles) =>
        '${tiles.reversed.takeWhile((t) => t == tiles.last).length}',
  ),
  miniature: const PileMiniature(),
  soundRuns: const ['land', 'pop_s0'],
  tileLook: const StackTileLook(),
  defeat: const (titleKey: 'defeatBoardFull', reasonKey: 'sortReason'),
  levelSelect: const (
    hintKey: 'levelSelectSortHint',
    bestKey: 'levelBestSort',
    tile: StackLevelTileLook(),
  ),
);
