import 'dart:async';

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:test/test.dart';

void main() {
  test('should_pull_every_game_when_the_connection_returns', () async {
    final connectivity = _Connectivity();
    final sync = _Sync();
    SyncController(connectivity, sync).start();

    connectivity.returns();

    expect(sync.calls, [true]);
  });

  test('should_tell_every_listener_when_a_sync_ends', () {
    final announcer = SyncAnnouncer();
    var told = 0;
    announcer
      ..addListener(() => told++)
      ..addListener(() => told++)
      ..onSyncEnded();

    expect(told, 2);
  });
}

class _Connectivity implements IConnectivity {
  void Function()? _action;

  void returns() => _action?.call();

  @override
  Future<bool> isOnline() async => true;

  @override
  void whenOnline(void Function() action) => _action = action;
}

class _Sync implements ISyncWithServerUseCase {
  final List<bool> calls = [];

  @override
  Future<SyncStatus> execute({bool includeAllGames = false}) async {
    calls.add(includeAllGames);
    return SyncStatus.synced;
  }
}
