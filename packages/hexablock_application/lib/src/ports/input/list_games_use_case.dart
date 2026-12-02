import '../../session/game_summary.dart';

/// See the games of the suite on the home screen (input port, FR-01).
abstract interface class ListGamesUseCase {
  /// One summary per registered game, in registration order.
  Future<List<GameSummary>> listGames();
}
