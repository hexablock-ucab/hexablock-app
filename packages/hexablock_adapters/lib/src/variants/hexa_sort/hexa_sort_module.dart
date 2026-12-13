import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import '../../levels/level_mapper.dart';
import '../level_presenter.dart';
import 'sort_level_mapper.dart';
import 'sort_state_mapper.dart';

/// Hexa Sort variant module in layer 3 (C-20, NFR-01, FR-16, FR-50, SORT-7,
/// RANK-1).
class HexaSortModule implements IVariantModule {
  /// Creates the Hexa Sort module.
  HexaSortModule(
    SortLevelMapper levelMapper,
    IRandomSource random,
    IScoringPolicy<SortState> scoring,
    ICascadeRule cascade,
    ILevelPresenter<SortLevel, SortMove, SortState> presenter, {
    this._levels = const LevelMapper(),
  }) : _levelMapper = levelMapper,
       _random = random,
       _scoring = scoring,
       _cascade = cascade,
       _presenter = presenter;

  final SortLevelMapper _levelMapper;
  final IRandomSource _random;
  final IScoringPolicy<SortState> _scoring;
  final ICascadeRule _cascade;
  final ILevelPresenter<SortLevel, SortMove, SortState> _presenter;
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
      HexaSortFactory(level, _random, _scoring, _cascade),
    );
    return GameSession<ColorStack, SortMove, SortState>(
      gameId,
      dto.levelId,
      assembled.engine,
      assembled.capabilities,
      assembled.progressModel,
      _presenter.forLevel(level),
      codec,
      dto.number,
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
      HexaSortFactory(level, _random, _scoring, _cascade),
      state,
    );
    return GameSession<ColorStack, SortMove, SortState>(
      gameId,
      dto.levelId,
      assembled.engine,
      assembled.capabilities,
      assembled.progressModel,
      _presenter.forLevel(level),
      codec,
      dto.number,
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
  int headlineOf(List<GameResult> records) =>
      records.fold(0, (sum, record) => sum + record.stats.stars);

  @override
  bool isBetter(GameResult candidate, GameResult best) =>
      SortLevelProgress.outranks(candidate, best);
}
