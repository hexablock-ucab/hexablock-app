import 'package:hexablock_application/hexablock_application.dart';

import 'view_model.dart';

/// The home screen: one card per registered game (FR-01).
///
/// "Continue" (FR-19) and the sync when the app opens (FR-15) arrive with
/// the saved game (E7) and the account (E8).
class HomeViewModel extends ViewModel {
  /// Creates the view model.
  HomeViewModel(this._listGames);

  final ListGamesUseCase _listGames;

  /// The game cards, once [load] finishes.
  List<GameSummary> games = const [];

  /// Reads the games.
  Future<void> load() async {
    games = await _listGames.listGames();
    notifyListeners();
  }
}
