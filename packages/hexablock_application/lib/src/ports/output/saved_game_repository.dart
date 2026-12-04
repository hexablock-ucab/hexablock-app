import '../../session/last_played.dart';
import '../../session/saved_game.dart';

/// One saved game per variant and the last game played (FR-16, FR-19,
/// ADR-0012).
abstract interface class ISavedGameRepository {
  /// Stores [game], replacing any earlier saved game of the same variant.
  Future<void> save(SavedGame game);

  /// Whether a saved game is stored for [gameId].
  Future<bool> hasSaved(String gameId);

  /// The stored saved game of [gameId]; only where [hasSaved].
  Future<SavedGame> load(String gameId);

  /// Removes any saved game stored for [gameId].
  Future<void> discard(String gameId);

  /// Remembers [game] as the last game played (Continue, FR-19).
  Future<void> rememberLastPlayed(LastPlayed game);

  /// Whether any game has been played before.
  Future<bool> hasLastPlayed();

  /// The last game played; only while [hasLastPlayed].
  Future<LastPlayed> lastPlayed();
}
