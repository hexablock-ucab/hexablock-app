import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/services.dart';
import 'package:hexablock_application/hexablock_application.dart';

/// Layer-4 driver adapting `connectivity_plus` [Connectivity] to the layer-2
/// [IConnectivity] output port (FR-15, NFR-02, ADR-0009).
class ConnectivityPlusMonitor implements IConnectivity {
  /// Wraps [connectivity] (creating a default instance when omitted).
  ConnectivityPlusMonitor([Connectivity? connectivity])
    : _connectivity = connectivity ?? Connectivity();

  final Connectivity _connectivity;
  StreamSubscription<List<ConnectivityResult>>? _subscription;
  final List<void Function()> _listeners = [];
  bool _wasOnline = false;

  @override
  Future<bool> isOnline() async {
    try {
      final results = await _connectivity.checkConnectivity();
      _wasOnline = _hasConnection(results);
      return _wasOnline;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  void whenOnline(void Function() action) {
    _listeners.add(action);
    _subscription ??= _subscribe();
  }

  StreamSubscription<List<ConnectivityResult>>? _subscribe() {
    try {
      return _connectivity.onConnectivityChanged.listen((results) {
        final online = _hasConnection(results);
        final recovered = !_wasOnline && online;
        _wasOnline = online;
        if (recovered) {
          for (final listener in List.of(_listeners)) {
            listener();
          }
        }
      }, onError: (_) {});
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Cancels the platform connectivity subscription.
  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
    _listeners.clear();
  }

  static bool _hasConnection(List<ConnectivityResult> results) =>
      results.any((r) => r != ConnectivityResult.none);
}
