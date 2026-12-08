import '../../session/game_summary.dart';

/// See the games of the suite on the home screen (FR-01, FR-08, FR-19).
abstract interface class IListGamesUseCase {
  /// The cards of the game selector, in registration order.
  Future<List<GameSummary>> execute();
}
