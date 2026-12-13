import 'dart:async';

import 'package:hexablock_application/hexablock_application.dart';

/// Layer-3 controller that wires connectivity-recovery events into
/// [ISyncWithServerUseCase] and serializes overlapping sync requests (FR-12,
/// FR-14, FR-15, ADR-0009 §1).
class SyncController {
  /// Creates the controller over [connectivity] and [sync].
  SyncController(
    IConnectivity connectivity,
    ISyncWithServerUseCase sync, {
    this._onStatusChanged,
  }) : _connectivity = connectivity,
       _sync = sync;

  final IConnectivity _connectivity;
  final ISyncWithServerUseCase _sync;
  final void Function(SyncStatus status)? _onStatusChanged;

  bool _started = false;
  Future<SyncStatus>? _inFlight;
  SyncStatus _lastStatus = SyncStatus.synced;

  /// The last status returned by a completed sync cycle.
  SyncStatus get lastStatus => _lastStatus;

  /// Subscribes once to [IConnectivity.whenOnline] so offline progress syncs
  /// automatically when network connectivity returns.
  void start() {
    if (_started) {
      return;
    }
    _started = true;
    // What another device did while this one was away arrives too (FR-12).
    _connectivity.whenOnline(() => unawaited(syncNow(includeAllGames: true)));
  }

  /// Triggers a sync cycle, coalescing concurrent calls onto the active run.
  Future<SyncStatus> syncNow({bool includeAllGames = false}) {
    final active = _inFlight;
    if (active != null && !includeAllGames) {
      return active;
    }
    final run = _run(includeAllGames: includeAllGames);
    _inFlight = run;
    return run;
  }

  Future<SyncStatus> _run({required bool includeAllGames}) async {
    try {
      final status = await _sync.execute(includeAllGames: includeAllGames);
      _lastStatus = status;
      _onStatusChanged?.call(status);
      return status;
    } finally {
      _inFlight = null;
    }
  }
}
