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

  /// Whether the levels are currently loading.
  bool get isLoading => _loading;

  /// Loads the levels of [gameId] and redraws.
  Future<void> load(String gameId) async {
    _loading = true;
    notifyListeners();
    _levels = await _listLevels.execute(gameId);
    _loading = false;
    notifyListeners();
  }
}
