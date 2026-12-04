import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import '../../levels/level_mapper.dart';
import 'fit_level_mapper.dart';

/// Hexa Fit variant module in layer 3 (C-20, NFR-01, FR-40, FIT-3, RANK-1).
class HexaFitModule implements IVariantModule {
  /// Creates the Hexa Fit module.
  HexaFitModule(
    FitLevelMapper levelMapper,
    IClock clock,
    IVariantPresenter<FitMove, FitState> presenter, {
    this._levels = const LevelMapper(),
  }) : _levelMapper = levelMapper,
       _clock = clock,
       _presenter = presenter;

  final FitLevelMapper _levelMapper;
  final IClock _clock;
  final IVariantPresenter<FitMove, FitState> _presenter;
  final LevelMapper _levels;

  @override
  String get gameId => 'hexa-fit';

  @override
  String get nameKey => 'gameFit';

  @override
  String get rulesKey => 'homeFitDescription';

  @override
  bool get hasLevels => true;

  @override
  bool get savesGames => false;

  @override
  IPlayableSession startSession(String levelDocument, int seed) {
    final dto = _levels.parse(levelDocument);
    final level = _levelMapper.toLevel(levelDocument);
    final assembled = const GameAssembler().newGame(
      HexaFitFactory(level, _clock),
    );
    return GameSession<int, FitMove, FitState>(
      gameId,
      dto.levelId,
      assembled.engine,
      assembled.capabilities,
      assembled.progressModel,
      _presenter,
    );
  }

  @override
  IPlayableSession resumeSession(SavedGame saved) =>
      throw UnsupportedError('$gameId does not save games in progress');

  @override
  bool checkLevel(String document) {
    try {
      final dto = _levels.parse(document);
      if (dto.gameId != gameId) {
        return false;
      }
      _levelMapper.toLevel(document);
      return true;
    } on FormatException {
      return false;
    } on InvalidValueError {
      return false;
    }
  }

  @override
  bool isBetter(GameResult candidate, GameResult best) {
    final stars = (candidate.stats['stars'] ?? 0) - (best.stats['stars'] ?? 0);
    if (stars != 0) {
      return stars > 0;
    }
    for (final key in const ['moves', 'seconds']) {
      final diff = (candidate.stats[key] ?? 0) - (best.stats[key] ?? 0);
      if (diff != 0) {
        return diff < 0;
      }
    }
    return candidate.achievedAt.isBefore(best.achievedAt);
  }
}
