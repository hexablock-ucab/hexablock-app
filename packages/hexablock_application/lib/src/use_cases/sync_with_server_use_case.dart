import '../ports/input/sync_with_server_use_case.dart';
import '../ports/output/connectivity.dart';
import '../ports/output/level_gateway.dart';
import '../ports/output/level_repository.dart';
import '../ports/output/progress_gateway.dart';
import '../ports/output/progress_repository.dart';
import '../ports/output/sync_listener.dart';
import '../services/current_player.dart';
import '../session/auth_session.dart';
import '../session/level_document.dart';
import '../session/progress_owner.dart';
import '../session/progress_record.dart';
import '../session/remote_error.dart';
import '../session/sync_answer.dart';
import '../session/sync_status.dart';
import '../variants/variant_module.dart';
import '../variants/variant_registry.dart';

/// Synchronizes incremental levels and player progress with the backend
/// following ADR-0009 (FR-12, FR-14, FR-15, FR-21, FR-23, C-22).
///
/// - Offline: changes nothing and returns [SyncStatus.offline].
/// - Levels (public): downloads definitions since the stored server cursor,
///   validates each item through its variant module, keeps valid levels only,
///   and stores the returned `syncedAt`.
/// - Progress (signed-in only): merges guest progress into the signed-in
///   account without touching other accounts, uploads pending games (or all
///   registered games when [includeAllGames] is true), reconciles responses
///   with `IVariantModule.isBetter` so in-flight improvements survive, clears
///   only the session on `401`, and isolates permanent rejected items.
class SyncWithServerUseCase implements ISyncWithServerUseCase {
  /// Creates the use case.
  SyncWithServerUseCase(
    ILevelRepository levels,
    ILevelGateway levelGateway,
    IProgressRepository progress,
    IProgressGateway progressGateway,
    VariantRegistry registry,
    CurrentPlayer player,
    IConnectivity connectivity,
    ISyncListener listener,
  ) : _levels = levels,
      _levelGateway = levelGateway,
      _progress = progress,
      _progressGateway = progressGateway,
      _registry = registry,
      _player = player,
      _connectivity = connectivity,
      _listener = listener;

  static final RegExp _levelIndexPattern = RegExp(r'^levels\[(\d+)\]');

  final ILevelRepository _levels;
  final ILevelGateway _levelGateway;
  final IProgressRepository _progress;
  final IProgressGateway _progressGateway;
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
      await _syncLevels();
    } on RemoteError catch (e) {
      levelsFailed = true;
      if (_isOfflineLike(e)) {
        hitOffline = true;
      }
    }

    if (!await _player.isSignedIn()) {
      if (hitOffline) {
        return SyncStatus.offline;
      }
      return levelsFailed ? SyncStatus.pending : SyncStatus.synced;
    }

    final session = await _player.session();
    final account = session.owner;

    await _migrateGuestProgressTo(account);

    final pending = (await _progress.pendingGames(account)).toSet();
    final gamesToSync = includeAllGames
        ? [for (final module in _registry.all()) module.gameId]
        : [
            for (final module in _registry.all())
              if (pending.contains(module.gameId)) module.gameId,
          ];

    var hasPending = false;
    for (final gameId in gamesToSync) {
      final module = _findModule(gameId);
      if (module == null) {
        continue;
      }
      final outcome = await _syncGame(module, account, session);
      switch (outcome) {
        case _GameSyncOutcome.synced:
          break;
        case _GameSyncOutcome.pending:
          hasPending = true;
        case _GameSyncOutcome.offline:
          hitOffline = true;
          hasPending = true;
        case _GameSyncOutcome.unauthorized:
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

  Future<void> _syncLevels() async {
    final cursor = await _levels.syncCursor();
    final page = await _levelGateway.fetchSince(cursor);
    final valid = <LevelDocument>[];
    for (final doc in page.levels) {
      final module = _findModule(doc.header.gameId);
      if (module != null && module.checkLevel(doc.document)) {
        valid.add(doc);
      }
    }
    if (valid.isNotEmpty) {
      await _levels.store(valid);
    }
    await _levels.keepSyncCursor(page.syncedAt);
  }

  Future<void> _migrateGuestProgressTo(ProgressOwner account) async {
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

  Future<_GameSyncOutcome> _syncGame(
    IVariantModule module,
    ProgressOwner account,
    AuthSession session,
  ) async {
    final gameId = module.gameId;
    final outbound = await _progress.allOf(account, gameId);
    final omittedLevelIds = <String>{};

    var sending = outbound;
    SyncAnswer answer;
    while (true) {
      try {
        answer = await _progressGateway.sync(gameId, sending, session);
        break;
      } on RemoteError catch (error) {
        if (error.kind == RemoteErrorKind.unauthorized) {
          return _GameSyncOutcome.unauthorized;
        }
        if (_isOfflineLike(error)) {
          return _GameSyncOutcome.offline;
        }
        if (!_isPermanentItemError(error)) {
          return _GameSyncOutcome.pending;
        }
        // The API may name one rejected entry per request, so each retry
        // leaves out what it named until the rest goes through (ADR-0009 §3).
        // Every pass drops an entry, so the loop ends.
        final rejected = _rejectedLevelIndices(error, sending.length);
        if (rejected.isEmpty) {
          return _GameSyncOutcome.pending;
        }
        omittedLevelIds.addAll([for (final i in rejected) sending[i].levelId]);
        sending = [
          for (var i = 0; i < sending.length; i++)
            if (!rejected.contains(i)) sending[i],
        ];
      }
    }

    if (!answer.authorized) {
      return _GameSyncOutcome.unauthorized;
    }

    final currentLocal = await _progress.allOf(account, gameId);
    final reconciledByLevel = <String, ProgressRecord>{
      for (final remote in answer.merged) remote.levelId: remote,
    };
    var localBeatServer = false;

    for (final local in currentLocal) {
      final remote = reconciledByLevel[local.levelId];
      if (remote == null) {
        reconciledByLevel[local.levelId] = local;
        if (!omittedLevelIds.contains(local.levelId)) {
          localBeatServer = true;
        }
      } else if (module.isBetter(local.best, remote.best)) {
        reconciledByLevel[local.levelId] = local;
        localBeatServer = true;
      }
    }

    final reconciled = reconciledByLevel.values.toList()
      ..sort((a, b) => a.levelId.compareTo(b.levelId));

    await _progress.replaceAll(account, gameId, reconciled);
    if (localBeatServer) {
      return _GameSyncOutcome.pending;
    }
    await _progress.clearPending(account, gameId);
    return _GameSyncOutcome.synced;
  }

  IVariantModule? _findModule(String gameId) {
    for (final module in _registry.all()) {
      if (module.gameId == gameId) {
        return module;
      }
    }
    return null;
  }

  static bool _isOfflineLike(RemoteError error) =>
      error.kind == RemoteErrorKind.offline ||
      error.kind == RemoteErrorKind.timeout;

  static bool _isPermanentItemError(RemoteError error) =>
      error.kind == RemoteErrorKind.validation ||
      error.kind == RemoteErrorKind.notFound;

  static Set<int> _rejectedLevelIndices(RemoteError error, int count) {
    final indices = <int>{};
    for (final detail in error.details) {
      final match = _levelIndexPattern.firstMatch(detail.field);
      if (match != null) {
        final index = int.tryParse(match.group(1)!);
        if (index != null && index >= 0 && index < count) {
          indices.add(index);
        }
      }
    }
    return indices;
  }
}

enum _GameSyncOutcome { synced, pending, offline, unauthorized }
