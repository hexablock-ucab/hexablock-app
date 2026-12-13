import 'dart:async';

import 'package:hexablock_application/hexablock_application.dart';

import 'view_model.dart';

/// The home screen: the game cards, Continue, account badge and sync
/// indicator (FR-01, FR-11, FR-15, FR-19, ADR-0009).
class HomeViewModel extends ViewModel {
  /// A view model over [listGames], with optional background [sync] and
  /// [getAccount] use cases.
  HomeViewModel(IListGamesUseCase listGames, {this._sync, this._getAccount})
    : _listGames = listGames;

  final IListGamesUseCase _listGames;
  final ISyncWithServerUseCase? _sync;
  final IGetAccountUseCase? _getAccount;
  List<GameSummary> _games = const [];
  AccountView _account = const AccountView.signedOut();
  SyncStatus _syncStatus = SyncStatus.synced;
  bool _isSyncing = false;

  /// The cards, in registration order.
  List<GameSummary> get games => _games;

  /// Whether a card is the last game played, so Continue is shown.
  bool get canContinue => _games.any((game) => game.isLastPlayed);

  /// The last game played, or null when none has been played yet.
  GameSummary? get lastPlayed {
    for (final game in _games) {
      if (game.isLastPlayed) {
        return game;
      }
    }
    return null;
  }

  /// Active account view (signed in or guest).
  AccountView get account => _account;

  /// Current synchronization status for the indicator chip (ADR-0009 §1).
  SyncStatus get syncStatus => _syncStatus;

  /// Whether a background or manual sync is currently running.
  bool get isSyncing => _isSyncing;

  /// Updates the displayed sync status (for example from [SyncController]).
  void updateSyncStatus(SyncStatus status) {
    if (_syncStatus == status) {
      return;
    }
    _syncStatus = status;
    notifyListeners();
  }

  /// Lists the games and redraws immediately, kicking off a non-blocking
  /// background sync when wired (ADR-0009 §1).
  Future<void> load({bool triggerSync = true}) async {
    _games = await _listGames.execute();
    if (_getAccount != null) {
      _account = await _getAccount.execute();
    }
    notifyListeners();
    if (triggerSync && _sync != null && !_isSyncing) {
      unawaited(syncNow());
    }
  }

  /// Runs a sync cycle and refreshes game cards and account state afterwards.
  Future<SyncStatus> syncNow() async {
    final sync = _sync;
    if (sync == null) {
      return _syncStatus;
    }
    _isSyncing = true;
    notifyListeners();
    try {
      // Every game, not only the ones with something to send: a device
      // without the account's progress has nothing pending (FR-12).
      _syncStatus = await sync.execute(includeAllGames: true);
      _games = await _listGames.execute();
      if (_getAccount != null) {
        _account = await _getAccount.execute();
      }
      return _syncStatus;
    } finally {
      _isSyncing = false;
      notifyListeners();
    }
  }
}
