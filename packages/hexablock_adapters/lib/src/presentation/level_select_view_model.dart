import 'package:hexablock_application/hexablock_application.dart';

import 'view_model.dart';

/// The level selector of a level-based game (FR-02, FR-04, LEVEL-1).
class LevelSelectViewModel extends ViewModel {
  /// A view model over [listLevels].
  LevelSelectViewModel(IListLevelsUseCase listLevels)
    : _listLevels = listLevels;

  final IListLevelsUseCase _listLevels;
  List<LevelSummary> _levels = const [];
  bool _loading = false;
  String _gameId = '';
  int _selected = 0;
  bool _picked = false;

  /// The levels of the active game in number order.
  List<LevelSummary> get levels => _levels;

  /// The level that currently has a saved game in progress, or null.
  LevelSummary? get savedLevel {
    for (final level in _levels) {
      if (level.hasSavedGame) {
        return level;
      }
    }
    return null;
  }

  /// The level the player is looking at, or null before the levels load.
  LevelSummary? get selectedLevel {
    for (final level in _levels) {
      if (level.number == _selected) {
        return level;
      }
    }
    return null;
  }

  /// How many levels the player has completed.
  int get completedCount => _levels.where((level) => level.hasBest).length;

  /// The stars the player has earned over every level.
  int get earnedStars => _levels.fold(
    0,
    (sum, level) => sum + (level.hasBest ? level.best['stars'] ?? 0 : 0),
  );

  /// Looks at level [number]; a locked one can be looked at, not played.
  void select(int number) {
    _picked = true;
    _selected = number;
    notifyListeners();
  }

  // The saved level, or else the next one to complete, or else the last.
  int _defaultSelection() {
    if (_levels.isEmpty) {
      return 0;
    }
    final next =
        savedLevel ??
        _levels.where((level) => level.unlocked && !level.hasBest).firstOrNull;
    return (next ?? _levels.last).number;
  }

  /// Whether the levels are currently loading.
  bool get isLoading => _loading;

  /// Loads the levels of [gameId] and redraws.
  Future<void> load(String gameId) async {
    if (gameId != _gameId) {
      _gameId = gameId;
      _levels = const [];
      _selected = 0;
    }
    _picked = false;
    _loading = true;
    notifyListeners();
    _levels = await _listLevels.execute(gameId);
    _selected = _defaultSelection();
    _loading = false;
    notifyListeners();
  }

  /// Reads the levels of the game on screen again, because the progress may
  /// have changed; the level the player chose stays chosen.
  Future<void> refresh() async {
    final gameId = _gameId;
    if (gameId.isEmpty || _loading) {
      return;
    }
    final levels = await _listLevels.execute(gameId);
    if (gameId != _gameId) {
      return;
    }
    _levels = levels;
    if (!_picked) {
      _selected = _defaultSelection();
    }
    notifyListeners();
  }
}
