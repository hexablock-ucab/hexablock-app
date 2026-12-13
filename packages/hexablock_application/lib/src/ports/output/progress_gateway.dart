import '../../session/auth_session.dart';
import '../../session/progress_record.dart';
import '../../session/sync_answer.dart';

/// Output port for remote progress synchronization (`PUT /progress/sync`;
/// FR-12, FR-21, NFR-02, ADR-0009).
abstract interface class IProgressGateway {
  /// Sends [local] progress for [gameId] using [session] and returns the
  /// server-merged result (or `authorized: false` on `401`). Throws
  /// `ProgressRejected` when the server refuses entries of [local] for good.
  Future<SyncAnswer> sync(
    String gameId,
    List<ProgressRecord> local,
    AuthSession session,
  );
}
