import '../ports/output/progress_repository.dart';
import '../session/progress_owner.dart';
import '../variants/variant_registry.dart';

/// The progress of the guest joins the account that signs in (FR-12,
/// ADR-0009 §2).
class GuestProgressMigration {
  /// Creates the migration.
  GuestProgressMigration(IProgressRepository progress, VariantRegistry registry)
    : _progress = progress,
      _registry = registry;

  final IProgressRepository _progress;
  final VariantRegistry _registry;

  /// Moves what the guest played on this device into [account], keeping the
  /// better result of each level.
  Future<void> migrateTo(ProgressOwner account) async {
    final guest = ProgressOwner.guest();
    for (final module in _registry.all()) {
      final guestRecords = await _progress.allOf(guest, module.gameId);
      if (guestRecords.isEmpty) {
        continue;
      }
      for (final record in guestRecords) {
        final hasAccountBest = await _progress.hasBest(
          account,
          module.gameId,
          record.levelId,
        );
        if (!hasAccountBest ||
            module.isBetter(
              record.best,
              (await _progress.bestOf(
                account,
                module.gameId,
                record.levelId,
              )).best,
            )) {
          await _progress.save(account, record);
        }
      }
      await _progress.discardAll(guest, module.gameId);
    }
  }
}
