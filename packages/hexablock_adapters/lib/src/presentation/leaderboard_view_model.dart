import 'package:hexablock_application/hexablock_application.dart';

import 'view_model.dart';

/// Plain-Dart view model for the Leaderboard screen (global per variant and
/// per-level rankings; FR-13, FR-22, RANK-1..3, ADR-0007).
class LeaderboardViewModel extends ViewModel {
  /// Creates the view model over [getLeaderboard] and optional [listLevels]
  /// (used to populate the level picker for level-based games).
  LeaderboardViewModel(
    IGetLeaderboardUseCase getLeaderboard, {
    required this._gameId,
    required this._listLevels,
    this._pageSize = 50,
  }) : _getLeaderboard = getLeaderboard;

  final IGetLeaderboardUseCase _getLeaderboard;
  final IListLevelsUseCase _listLevels;
  final int _pageSize;

  String _gameId;
  String _levelId = '';
  bool _hasLevels = false;
  bool _byLevel = false;
  List<LevelSummary> _availableLevels = const [];
  List<LeaderboardEntry> _entries = const [];
  int _page = 0;
  bool _hasMore = false;
  bool _isStale = false;
  DateTime _loadedAt = DateTime.utc(1970);
  bool _isLoading = false;
  bool _isOffline = false;
  bool _hasError = false;
  int _latestRequest = 0;

  /// Currently selected game variant id.
  String get gameId => _gameId;

  /// Currently selected level id (empty when viewing a global leaderboard).
  String get levelId => _levelId;

  /// Whether the selected variant supports per-level rankings.
  bool get hasLevels => _hasLevels;

  /// Whether the view is showing a per-level leaderboard (vs global).
  bool get byLevel => _byLevel;

  /// Levels available in the picker for the current level-based variant.
  List<LevelSummary> get availableLevels => _availableLevels;

  /// Loaded leaderboard rows.
  List<LeaderboardEntry> get entries => _entries;

  /// Signed-in player's row when present in the loaded page, else null.
  LeaderboardEntry? get myEntry {
    for (final entry in _entries) {
      if (entry.isMine) {
        return entry;
      }
    }
    return null;
  }

  /// Current 0-based page index.
  int get page => _page;

  /// Whether another page may be available.
  bool get hasMore => _hasMore;

  /// Whether the rows on screen are the ones remembered because the server
  /// could not be asked.
  bool get isStale => _isStale;

  /// When the rows on screen were loaded (UTC).
  DateTime get loadedAt => _loadedAt;

  /// Whether a request is in flight.
  bool get isLoading => _isLoading;

  /// Whether the last request failed due to offline/timeout.
  bool get isOffline => _isOffline;

  /// Whether the last request failed with a non-offline API error.
  bool get hasError => _hasError;

  /// Loads page [page] for [gameId] and [levelId] (empty for global).
  Future<void> load(String gameId, String levelId, int page) async {
    // A slow answer (a cold server) must not replace a later selection.
    final request = ++_latestRequest;
    _gameId = gameId;
    _levelId = levelId;
    _byLevel = levelId.isNotEmpty;
    _page = page;
    _isLoading = true;
    _isOffline = false;
    _hasError = false;
    if (page == 0) {
      _entries = const [];
      _isStale = false;
    }
    notifyListeners();

    try {
      final loaded = await _getLeaderboard.execute(gameId, levelId, page);
      if (request != _latestRequest) {
        return;
      }
      final fetched = loaded.entries;
      _entries = page == 0
          ? fetched
          : List.unmodifiable([..._entries, ...fetched]);
      _hasMore = fetched.length >= _pageSize;
      _isStale = _isStale || loaded.isStale;
      _loadedAt = loaded.loadedAt;
    } on RemoteError catch (e) {
      if (request != _latestRequest) {
        return;
      }
      if (e.kind == RemoteErrorKind.offline ||
          e.kind == RemoteErrorKind.timeout) {
        _isOffline = true;
      } else {
        _hasError = true;
      }
    } finally {
      if (request == _latestRequest) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  /// Selects a variant tab, loading its level list when [hasLevels] is true.
  Future<void> selectGame(
    String gameId, {
    required bool hasLevels,
    bool preferByLevel = true,
  }) async {
    _gameId = gameId;
    _hasLevels = hasLevels;
    _entries = const [];
    _isStale = false;
    if (!hasLevels) {
      _availableLevels = const [];
      _byLevel = false;
      await load(gameId, '', 0);
      return;
    }

    _availableLevels = await _listLevels.execute(gameId);
    if (preferByLevel && _availableLevels.isNotEmpty) {
      _byLevel = true;
      await load(gameId, _availableLevels.first.levelId, 0);
    } else {
      _byLevel = false;
      await load(gameId, '', 0);
    }
  }

  /// Toggles between per-level and global ranking on a level-based variant.
  Future<void> selectScope({required bool byLevel}) async {
    if (!_hasLevels || _byLevel == byLevel) {
      return;
    }
    _byLevel = byLevel;
    final targetLevel = byLevel && _availableLevels.isNotEmpty
        ? (_levelId.isNotEmpty ? _levelId : _availableLevels.first.levelId)
        : '';
    await load(_gameId, targetLevel, 0);
  }

  /// Selects a specific level on a level-based variant.
  Future<void> selectLevel(String levelId) async {
    if (!_hasLevels) {
      return;
    }
    _byLevel = true;
    await load(_gameId, levelId, 0);
  }

  /// Loads the next page when [hasMore] is true and idle.
  Future<void> loadNextPage() async {
    if (_isLoading || !_hasMore) {
      return;
    }
    await load(_gameId, _levelId, _page + 1);
  }

  /// Loads again what could not be loaded or is only remembered, for when the
  /// connection returns.
  Future<void> refreshIfOutdated() async {
    if (_isStale || _isOffline || _hasError) {
      await retry();
    }
  }

  /// Retries loading the current selection from page 0.
  Future<void> retry() => load(_gameId, _levelId, 0);
}
