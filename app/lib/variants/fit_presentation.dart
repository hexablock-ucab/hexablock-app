import '../game/level_tile_look.dart';
import '../leaderboard/game_miniature.dart';
import '../rendering/board_palette.dart';
import '../rendering/onix/tile_look.dart';
import 'sample_board.dart';
import 'variant_presentation.dart';

/// How the screens show Hexa Fit.
VariantPresentation fitPresentation() => VariantPresentation(
  howTo: const (
    gameId: 'hexa-fit',
    nameKey: 'gameFit',
    sections: [
      (
        headingKey: 'howToGoal',
        textKey: 'howToFitStep1',
        levelTextKey: '',
        levelFigures: {},
      ),
      (
        headingKey: 'howToControls',
        textKey: 'howToFitStep2',
        levelTextKey: '',
        levelFigures: {},
      ),
      (
        headingKey: 'howToStarsHeading',
        textKey: 'howToFitStars',
        levelTextKey: 'howToFitStarsOfLevel',
        levelFigures: {'moves': 'hudMoves', 'time': 'hudTime'},
      ),
    ],
    stopsClock: true,
  ),
  preview: sampleBoard(2, {
    (0, -2): ['piece-0'],
    (1, -2): ['piece-0'],
    (-1, -1): ['piece-0'],
    (2, -2): ['piece-1'],
    (2, -1): ['piece-1'],
    (1, -1): ['piece-1'],
    (-2, 1): ['piece-2'],
    (-1, 1): ['piece-2'],
    (-2, 2): ['piece-2'],
  }),
  miniature: const PieceMiniature(),
  soundRuns: const ['pop_s0'],
  tileLook: const OutlineTileLook(.9, tileKeyOf: BoardPalette.tileKeyOf),
  levelSelect: const (
    hintKey: 'levelSelectFitHint',
    bestKey: 'levelBestFit',
    tile: FlatLevelTileLook(),
  ),
  timed: true,
);
