import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// Hexa Lines variant module in layer 3 (C-20, NFR-01, FR-16, FR-30, RANK-1).
class HexaLinesModule implements IVariantModule {
  /// Creates the Hexa Lines module.
  HexaLinesModule(
    List<LinesPiece> catalog,
    IRandomSource random,
    ITopology topology,
    int radius,
    IScoringPolicy<LinesState> scoring,
    ILineClearRule<TileColor> clearRule,
    IVariantPresenter<LinesMove, LinesState> presenter,
    IStateCodec<LinesState> codec,
  ) : _catalog = List.unmodifiable(catalog),
      _random = random,
      _topology = topology,
      _radius = radius,
      _scoring = scoring,
      _clearRule = clearRule,
      _presenter = presenter,
      _codec = codec;

  final List<LinesPiece> _catalog;
  final IRandomSource _random;
  final IScoringPolicy<LinesState> _scoring;
  final ILineClearRule<TileColor> _clearRule;
  final ITopology _topology;
  final int _radius;
  final IVariantPresenter<LinesMove, LinesState> _presenter;
  final IStateCodec<LinesState> _codec;

  @override
  String get gameId => 'hexa-lines';

  @override
  String get nameKey => 'gameLines';

  @override
  String get rulesKey => 'homeLinesDescription';

  @override
  bool get hasLevels => false;

  @override
  bool get savesGames => true;

  @override
  IPlayableSession startSession(String levelDocument, int seed) {
    final factory = HexaLinesFactory(
      _catalog,
      seed,
      _random,
      _topology,
      _radius,
      _scoring,
      _clearRule,
    );
    final assembled = const GameAssembler().newGame(factory);
    return GameSession<TileColor, LinesMove, LinesState>(
      gameId,
      '',
      assembled.engine,
      assembled.capabilities,
      assembled.progressModel,
      _presenter,
      _codec,
    );
  }

  @override
  IPlayableSession resumeSession(SavedGame saved, [String levelDocument = '']) {
    final state = _codec.decode(saved.payload);
    final factory = HexaLinesFactory(
      _catalog,
      state.sourceCursor,
      _random,
      _topology,
      _radius,
      _scoring,
      _clearRule,
    );
    final assembled = const GameAssembler().resumeGame(factory, state);
    return GameSession<TileColor, LinesMove, LinesState>(
      gameId,
      '',
      assembled.engine,
      assembled.capabilities,
      assembled.progressModel,
      _presenter,
      _codec,
    );
  }

  @override
  bool checkLevel(String document) => false;

  @override
  int headlineOf(List<GameResult> records) => records.first.stats.score;

  @override
  bool isBetter(GameResult candidate, GameResult best) =>
      const HighScoreProgress().isBetter(candidate, best);
}
