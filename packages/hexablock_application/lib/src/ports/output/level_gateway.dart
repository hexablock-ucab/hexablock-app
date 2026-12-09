import '../../session/level_page.dart';

/// Output port for public incremental level downloads
/// (`GET /levels?updatedAfter=...`; FR-14, FR-23, NFR-02, ADR-0009).
abstract interface class ILevelGateway {
  /// Fetches level definitions created or updated at or after [cursor], or all
  /// levels when [cursor] is null, together with the server's `syncedAt`.
  Future<LevelPage> fetchSince(DateTime? cursor);
}
