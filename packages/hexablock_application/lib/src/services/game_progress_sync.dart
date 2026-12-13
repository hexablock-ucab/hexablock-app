import '../ports/output/progress_gateway.dart';
import '../ports/output/progress_repository.dart';
import '../session/auth_session.dart';
import '../session/progress_owner.dart';
import '../session/progress_record.dart';
import '../session/progress_rejected.dart';
import '../session/remote_error.dart';
import '../session/sync_answer.dart';
import '../variants/variant_module.dart';

/// How the synchronization of one game ended.
enum GameSyncOutcome {
  /// Everything is on both sides.
  synced,

  /// Something is left to send.
  pending,

  /// The server could not be reached.
  offline,

  /// The session expired.
  unauthorized,
}

/// Synchronizes the progress of one game of an account (FR-21, ADR-0009 §3).
class GameProgressSync {
  /// Creates the service.
  GameProgressSync(IProgressRepository progress, IProgressGateway gateway)
    : _progress = progress,
      _gateway = gateway;

  final IProgressRepository _progress;
  final IProgressGateway _gateway;

  /// Uploads what [account] holds of the game of [module] and keeps what the
  /// server answers, never losing a better local result.
  Future<GameSyncOutcome> sync(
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
        answer = await _gateway.sync(gameId, sending, session);
        break;
      } on ProgressRejected catch (rejection) {
        // The server may name one rejected entry per request, so each retry
        // leaves out what it named until the rest goes through (ADR-0009 §3).
        // Every pass drops an entry, so the loop ends.
        final kept = [
          for (final record in sending)
            if (!rejection.levelIds.contains(record.levelId)) record,
        ];
        if (kept.length == sending.length) {
          return GameSyncOutcome.pending;
        }
        omittedLevelIds.addAll(rejection.levelIds);
        sending = kept;
      } on RemoteError catch (error) {
        if (error.kind == RemoteErrorKind.unauthorized) {
          return GameSyncOutcome.unauthorized;
        }
        return error.isUnreachable
            ? GameSyncOutcome.offline
            : GameSyncOutcome.pending;
      }
    }

    if (!answer.authorized) {
      return GameSyncOutcome.unauthorized;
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
      return GameSyncOutcome.pending;
    }
    await _progress.clearPending(account, gameId);
    return GameSyncOutcome.synced;
  }
}
