import 'package:hexablock_application/hexablock_application.dart';

import '../common/how_to_play.dart';
import '../game/defeat_message.dart';
import '../game/level_select_screen.dart';
import '../leaderboard/game_miniature.dart';
import '../rendering/onix/tile_look.dart';

/// Everything the screens need to show one variant; adding a variant adds one
/// of these and nothing else in layer 4 (NFR-01, C-12).
class VariantPresentation {
  /// The presentation of one game.
  const VariantPresentation({
    required this.howTo,
    required this.preview,
    required this.miniature,
    required this.soundRuns,
    this.tileLook,
    this.entryBoard,
    this.defeat,
    this.levelSelect,
    this.timed = false,
    this.framesRows = false,
  });

  /// How the game is played (FR-17).
  final HowToPlay howTo;

  /// The thumbnail of its home card (spec §6.2): decoration, not a level.
  final BoardView preview;

  /// Its miniature in the ranking.
  final IGameMiniature miniature;

  /// The sounds of many pitches it plays, loaded when it opens (spec §10.2).
  final List<String> soundRuns;

  /// How it draws its tiles; null for the look the app shares (C-31).
  final ITileLook? tileLook;

  /// The sample board of its entry, in a game without levels (spec §6.7).
  final BoardView? entryBoard;

  /// What it says when it is lost; null in a game that cannot be lost.
  final DefeatWords? defeat;

  /// How its level select draws and describes its levels, in a level game.
  final LevelSelectLook? levelSelect;

  /// Whether its level ranking shows the time.
  final bool timed;

  /// Whether its board frames the rows a held piece would fill.
  final bool framesRows;
}
