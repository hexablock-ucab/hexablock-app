import '../ports/input/sync_with_server_use_case.dart';
import '../services/server_sync.dart';
import '../session/sync_status.dart';

/// The synchronization the app asks for (ADR-0009).
class SyncWithServerUseCase implements ISyncWithServerUseCase {
  /// Creates the use case.
  SyncWithServerUseCase(ServerSync sync) : _sync = sync;

  final ServerSync _sync;

  @override
  Future<SyncStatus> execute({bool includeAllGames = false}) =>
      _sync.run(includeAllGames: includeAllGames);
}
