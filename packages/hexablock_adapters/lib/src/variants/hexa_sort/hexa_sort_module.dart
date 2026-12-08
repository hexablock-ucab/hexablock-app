import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import '../../levels/level_mapper.dart';
import 'sort_level_mapper.dart';
import 'sort_state_mapper.dart';

/// Hexa Sort variant module in layer 3 (C-20, NFR-01, FR-16, FR-50, SORT-7,
/// RANK-1).
class HexaSortModule implements IVariantModule {
  /// Creates the Hexa Sort module.
  HexaSortModule(
    SortLevelMapper levelMapper,
    IRandomSource random,
    IVariantPresenter<SortMove, SortState> presenter, {
    this._levels = const LevelMapper(),
  }) : _levelMapper = levelMapper,
       _random = random,
       _presenter = presenter;

  final SortLevelMapper _levelMapper;
  final IRandomSource _random;
  final IVariantPresenter<SortMove, SortState> _presenter;
  final LevelMapper _levels;

  @override
  String get gameId => 'hexa-sort';

  @override
  String get nameKey => 'gameSort';

  @override
  String get rulesKey => 'homeSortDescription';

  @override
  bool get hasLevels => true;

  @override
  bool get savesGames => true;

  @override
  IPlayableSession startSession(String levelDocument, int seed) {
    final dto = _levels.parse(levelDocument);
    final level = _levelMapper.toLevel(levelDocument);
    final codec = SortStateMapper(
      _levelMapper.topologyOf(levelDocument),
      level.trayFrom(_random),
    );
    final assembled = const GameAssembler().newGame(
      HexaSortFactory(level, _random),
    );
    return GameSession<ColorStack, SortMove, SortState>(
      gameId,
      dto.levelId,
      assembled.engine,
      assembled.capabilities,
      assembled.progressModel,
      _presenter,
      codec,
    );
  }

  @override
  IPlayableSession resumeSession(SavedGame saved, [String levelDocument = '']) {
    final dto = _levels.parse(levelDocument);
    final level = _levelMapper.toLevel(levelDocument);
    final codec = SortStateMapper(
      _levelMapper.topologyOf(levelDocument),
      level.trayFrom(_random),
    );
    final state = codec.decode(saved.payload);
    final assembled = const GameAssembler().resumeGame(
      HexaSortFactory(level, _random),
      state,
    );
    return GameSession<ColorStack, SortMove, SortState>(
      gameId,
      dto.levelId,
      assembled.engine,
      assembled.capabilities,
      assembled.progressModel,
      _presenter,
      codec,
    );
  }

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
    final moves = (candidate.stats['moves'] ?? 0) - (best.stats['moves'] ?? 0);
    if (moves != 0) {
      return moves < 0;
    }
    return candidate.achievedAt.isBefore(best.achievedAt);
  }
}
