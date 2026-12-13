import 'package:hexablock_application/hexablock_application.dart';

/// Passes the end of a sync on to whatever shows the player's progress, which
/// reads it again (FR-12).
class SyncAnnouncer implements ISyncListener {
  final List<void Function()> _listeners = [];

  /// Calls [listener] after every sync.
  void addListener(void Function() listener) => _listeners.add(listener);

  @override
  void onSyncEnded() {
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }
}
