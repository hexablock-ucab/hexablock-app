import '../leaderboard/game_miniature.dart';
import 'sample_board.dart';
import 'variant_presentation.dart';

/// How the screens show Hexa Lines.
VariantPresentation linesPresentation() => VariantPresentation(
  howTo: const (
    gameId: 'hexa-lines',
    nameKey: 'gameLines',
    sections: [
      (
        headingKey: 'howToGoal',
        textKey: 'howToLinesStep1',
        levelTextKey: '',
        levelFigures: {},
      ),
      (
        headingKey: 'howToControls',
        textKey: 'howToLinesStep2',
        levelTextKey: '',
        levelFigures: {},
      ),
      (
        headingKey: 'howToEnd',
        textKey: 'howToLinesStep3',
        levelTextKey: '',
        levelFigures: {},
      ),
    ],
    stopsClock: false,
  ),
  preview: sampleBoard(2, {
    (-2, 1): ['violet'],
    (-1, 1): ['violet'],
    (0, 1): ['violet'],
    (1, 1): ['violet'],
    (-1, -1): ['orange'],
    (0, -1): ['orange'],
    (0, -2): ['cyan'],
    (1, -2): ['cyan'],
    (2, -1): ['red'],
    (1, 0): ['green'],
    (-2, 2): ['yellow'],
    (0, 2): ['red'],
  }),
  miniature: const RowMiniature(),
  soundRuns: const ['pop_s0', 'pop_s2', 'pop_s4', 'pop_s6'],
  entryBoard: sampleBoard(3, {
    (-1, -2): ['red'],
    (0, -2): ['red'],
    (1, -3): ['cyan'],
    (2, -3): ['cyan'],
    (2, -2): ['cyan'],
    (-3, 1): ['violet'],
    (-2, 1): ['violet'],
    (-1, 1): ['orange'],
    (0, 0): ['yellow'],
    (1, 0): ['yellow'],
    (0, 1): ['yellow'],
    (3, -2): ['orange'],
    (2, 0): ['green'],
    (1, 1): ['green'],
    (-3, 3): ['cyan'],
    (-2, 3): ['cyan'],
    (-1, 2): ['violet'],
    (0, 3): ['red'],
    (-3, 0): ['orange'],
    (3, 0): ['green'],
  }),
  defeat: const (titleKey: 'noMoves', reasonKey: 'linesOverLead'),
  framesRows: true,
);
