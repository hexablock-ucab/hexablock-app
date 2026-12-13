import '../ports/input/sync_with_server_use_case.dart';
import '../ports/output/connectivity.dart';
import '../ports/output/progress_repository.dart';
import '../ports/output/sync_listener.dart';
import '../services/current_player.dart';
import '../services/game_progress_sync.dart';
import '../services/guest_progress_migration.dart';
import '../services/level_downloader.dart';
import '../session/remote_error.dart';
import '../session/sync_status.dart';
import '../variants/variant_registry.dart';

/// Synchronizes incremental levels and player progress with the backend
/// following ADR-0009 (FR-12, FR-14, FR-15, FR-21, FR-23, C-22).
///
/// - Offline: changes nothing and returns [SyncStatus.offline].
/// - Levels (public): downloads what was published since the last time.
/// - Progress (signed-in only): merges guest progress into the signed-in
///   account without touching other accounts, then synchronizes the pending
///   games (or all registered games when [includeAllGames] is true), and
///   clears only the session when it expired.
class SyncWithServerUseCase implements ISyncWithServerUseCase {
  /// Creates the use case.
  SyncWithServerUseCase(
    LevelDownloader levels,
    GuestProgressMigration migration,
    GameProgressSync games,
    IProgressRepository progress,
    VariantRegistry registry,
    CurrentPlayer player,
    IConnectivity connectivity,
    ISyncListener listener,
  ) : _levels = levels,
      _migration = migration,
      _games = games,
      _progress = progress,
      _registry = registry,
      _player = player,
      _connectivity = connectivity,
      _listener = listener;

  final LevelDownloader _levels;
  final GuestProgressMigration _migration;
  final GameProgressSync _games;
  final IProgressRepository _progress;
  final VariantRegistry _registry;
  final CurrentPlayer _player;
  final IConnectivity _connectivity;
  final ISyncListener _listener;

  @override
  Future<SyncStatus> execute({bool includeAllGames = false}) async {
    try {
      return await _sync(includeAllGames: includeAllGames);
    } finally {
      _listener.onSyncEnded();
    }
  }

  Future<SyncStatus> _sync({required bool includeAllGames}) async {
    if (!await _connectivity.isOnline()) {
      return SyncStatus.offline;
    }

    var hitOffline = false;
    var levelsFailed = false;

    try {
      await _levels.download();
    } on RemoteError catch (e) {
      levelsFailed = true;
      hitOffline = e.isUnreachable;
    }

    if (!await _player.isSignedIn()) {
      if (hitOffline) {
        return SyncStatus.offline;
      }
      return levelsFailed ? SyncStatus.pending : SyncStatus.synced;
    }

    final session = await _player.session();
    final account = session.owner;

    await _migration.migrateTo(account);

    final pending = (await _progress.pendingGames(account)).toSet();
    final gamesToSync = [
      for (final module in _registry.all())
        if (includeAllGames || pending.contains(module.gameId)) module,
    ];

    var hasPending = false;
    for (final module in gamesToSync) {
      switch (await _games.sync(module, account, session)) {
        case GameSyncOutcome.synced:
          break;
        case GameSyncOutcome.pending:
          hasPending = true;
        case GameSyncOutcome.offline:
          hitOffline = true;
          hasPending = true;
        case GameSyncOutcome.unauthorized:
          await _player.forget();
          return SyncStatus.pending;
      }
    }

    final stillPending = (await _progress.pendingGames(account)).isNotEmpty;
    if (hitOffline) {
      return SyncStatus.offline;
    }
    if (hasPending || stillPending || levelsFailed) {
      return SyncStatus.pending;
    }
    return SyncStatus.synced;
  }
}
