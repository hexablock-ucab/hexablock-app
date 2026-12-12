import '../../session/last_played.dart';
import '../../session/progress_owner.dart';
import '../../session/saved_game.dart';

/// One saved game per owner and variant, and the last game each owner played
/// (FR-16, FR-19, ADR-0009 §6, ADR-0012).
///
/// An owner reads and changes only its own games, so accounts that share a
/// device, and the guest, never mix them.
abstract interface class ISavedGameRepository {
  /// Stores [game] for [owner], replacing its earlier saved game of the same
  /// variant.
  Future<void> save(ProgressOwner owner, SavedGame game);

  /// Whether [owner] has a saved game of [gameId].
  Future<bool> hasSaved(ProgressOwner owner, String gameId);

  /// The saved game of [gameId] that [owner] has; only where [hasSaved].
  Future<SavedGame> load(ProgressOwner owner, String gameId);

  /// Removes the saved game of [gameId] that [owner] has, if any.
  Future<void> discard(ProgressOwner owner, String gameId);

  /// Remembers [game] as the last game [owner] played (Continue, FR-19).
  Future<void> rememberLastPlayed(ProgressOwner owner, LastPlayed game);

  /// Whether [owner] has played any game before.
  Future<bool> hasLastPlayed(ProgressOwner owner);

  /// The last game [owner] played; only while [hasLastPlayed].
  Future<LastPlayed> lastPlayed(ProgressOwner owner);
}
