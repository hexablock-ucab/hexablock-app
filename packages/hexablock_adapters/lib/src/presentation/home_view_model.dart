import 'package:hexablock_application/hexablock_application.dart';

import 'view_model.dart';

/// The home screen: the game cards and Continue (FR-01, FR-15, FR-19).
///
/// The sync indicator comes in with the sync use case (ADR-0009).
class HomeViewModel extends ViewModel {
  /// A view model over [listGames].
  HomeViewModel(IListGamesUseCase listGames) : _listGames = listGames;

  final IListGamesUseCase _listGames;
  List<GameSummary> _games = const [];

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

  /// Lists the games and redraws.
  Future<void> load() async {
    _games = await _listGames.execute();
    notifyListeners();
  }
}
