import 'package:hexablock_engine/hexablock_engine.dart';

import '../session/saved_game.dart';
import 'playable_session.dart';

/// The extension contract of a variant, without type parameters (C-20,
/// NFR-01); an output port implemented by each variant module in layer 3.
abstract interface class IVariantModule {
  /// The id of the game.
  String get gameId;

  /// The key of its name in the texts of the app.
  String get nameKey;

  /// The key of its rules (How to play, FR-17).
  String get rulesKey;

  /// Whether it is played by levels.
  bool get hasLevels;

  /// Whether it saves games in progress (FR-16).
  bool get savesGames;

  /// Starts a new session for [levelDocument] (empty for endless) and [seed].
  IPlayableSession startSession(String levelDocument, int seed);

  /// Resumes a previously saved game with [levelDocument] (empty for endless
  /// variants); only where [savesGames].
  IPlayableSession resumeSession(SavedGame saved, [String levelDocument = '']);

  /// Checks whether a downloaded level [document] is valid for this variant.
  bool checkLevel(String document);

  /// The figure the card of the game shows, from the best results the player
  /// keeps in it, which are never none (FR-08).
  int headlineOf(List<GameResult> records);

  /// Whether [candidate] is better than [best] under this variant's RANK-1
  /// order.
  bool isBetter(GameResult candidate, GameResult best);
}
