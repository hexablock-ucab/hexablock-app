import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// The four games known only by their RANK-1 order, which the progress
/// repository asks the registry for; the order is the engine's.
VariantRegistry rankedVariants() => VariantRegistry()
  ..register(_RankedGame('hexa-lines', const HighScoreProgress().isBetter))
  ..register(_RankedGame('hexa-merge', const HighScoreProgress().isBetter))
  ..register(const _RankedGame('hexa-fit', FitLevelProgress.outranks))
  ..register(const _RankedGame('hexa-sort', SortLevelProgress.outranks));

class _RankedGame implements IVariantModule {
  const _RankedGame(this.gameId, this._order);

  @override
  final String gameId;

  final bool Function(GameResult candidate, GameResult best) _order;

  @override
  String get nameKey => 'name.$gameId';

  @override
  String get rulesKey => 'rules.$gameId';

  @override
  bool get hasLevels => false;

  @override
  bool get savesGames => false;

  @override
  IPlayableSession startSession(String levelDocument, int seed) =>
      throw UnimplementedError();

  @override
  IPlayableSession resumeSession(
    SavedGame saved, [
    String levelDocument = '',
  ]) => throw UnimplementedError();

  @override
  bool checkLevel(String document) => false;

  @override
  int headlineOf(List<GameResult> records) => hasLevels
      ? records.fold(0, (sum, record) => sum + record.stats.stars)
      : records.first.stats.score;

  @override
  bool isBetter(GameResult candidate, GameResult best) =>
      _order(candidate, best);
}
