import '../../session/progress_owner.dart';
import '../../session/progress_record.dart';

/// Local store of the best result per owner, game and level (FR-08, FR-12,
/// ADR-0009, ADR-0012).
abstract interface class IProgressRepository {
  /// Whether [owner] has a stored best for [gameId] and [levelId].
  Future<bool> hasBest(ProgressOwner owner, String gameId, String levelId);

  /// The stored best for [owner], [gameId] and [levelId]; only where [hasBest].
  Future<ProgressRecord> bestOf(
    ProgressOwner owner,
    String gameId,
    String levelId,
  );

  /// Every stored record for [owner] in [gameId].
  Future<List<ProgressRecord>> allOf(ProgressOwner owner, String gameId);

  /// Stores [record] for [owner] when there is none or [replaces] accepts it
  /// over the stored one, and marks its game pending sync; answers whether it
  /// was stored. Reading, asking and writing are one transaction.
  Future<bool> saveWhen(
    ProgressOwner owner,
    ProgressRecord record,
    bool Function(ProgressRecord stored) replaces,
  );

  /// Replaces every stored record of [owner] in [gameId] with [records].
  Future<void> replaceAll(
    ProgressOwner owner,
    String gameId,
    List<ProgressRecord> records,
  );

  /// Removes every stored record of [owner] in [gameId].
  Future<void> discardAll(ProgressOwner owner, String gameId);

  /// The game ids pending sync for [owner].
  Future<List<String>> pendingGames(ProgressOwner owner);

  /// Clears the pending-sync mark of [gameId] for [owner].
  Future<void> clearPending(ProgressOwner owner, String gameId);
}
