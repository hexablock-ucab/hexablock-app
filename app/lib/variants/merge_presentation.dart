import '../leaderboard/game_miniature.dart';
import '../rendering/onix/tile_look.dart';
import 'sample_board.dart';
import 'variant_presentation.dart';

/// How the screens show Hexa Merge.
VariantPresentation mergePresentation() => VariantPresentation(
  howTo: const (
    gameId: 'hexa-merge',
    nameKey: 'gameMerge',
    sections: [
      (
        headingKey: 'howToGoal',
        textKey: 'howToMergeStep1',
        levelTextKey: '',
        levelFigures: {},
      ),
      (
        headingKey: 'howToControls',
        textKey: 'howToMergeStep2',
        levelTextKey: '',
        levelFigures: {},
      ),
      (
        headingKey: 'howToEnd',
        textKey: 'howToMergeStep3',
        levelTextKey: '',
        levelFigures: {},
      ),
    ],
    stopsClock: false,
  ),
  preview: sampleBoard(1, {
    (0, -1): ['merge-4'],
    (1, -1): ['merge-2'],
    (-1, 0): ['merge-64'],
    (0, 0): ['merge-256'],
    (1, 0): ['merge-16'],
    (-1, 1): ['merge-8'],
    (0, 1): ['merge-2048'],
  }, label: (tiles) => tiles.single.substring('merge-'.length)),
  miniature: const GoalMiniature(),
  soundRuns: const ['merge'],
  tileLook: NumberTileLook(),
  entryBoard: sampleBoard(2, {
    (0, -2): ['merge-2'],
    (1, -2): ['merge-16'],
    (2, -2): ['merge-64'],
    (-1, -1): ['merge-8'],
    (0, -1): ['merge-32'],
    (1, -1): ['merge-128'],
    (-2, 0): ['merge-4'],
    (-1, 0): ['merge-256'],
    (0, 0): ['merge-2048'],
    (1, 0): ['merge-512'],
    (-2, 1): ['merge-2'],
    (-1, 1): ['merge-1024'],
    (0, 1): ['merge-8'],
    (-1, 2): ['merge-4'],
  }, label: (tiles) => tiles.single.substring('merge-'.length)),
  defeat: const (titleKey: 'noMoves', reasonKey: 'mergeOverLead'),
);
