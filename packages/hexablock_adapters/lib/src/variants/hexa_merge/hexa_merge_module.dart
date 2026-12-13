import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// Hexa Merge variant module in layer 3 (C-20, NFR-01, FR-16, FR-60, RANK-1).
class HexaMergeModule implements IVariantModule {
  /// Creates the Hexa Merge module.
  HexaMergeModule(
    IRandomSource random,
    ITopology topology,
    int radius,
    IScoringPolicy<MergeState> scoring,
    ISlideMergeRule<NumberTile> slideRule,
    IVariantPresenter<MergeMove, MergeState> presenter,
    IStateCodec<MergeState> codec, {
    this._fourPerHundred = 10,
  }) : _random = random,
       _topology = topology,
       _radius = radius,
       _scoring = scoring,
       _slideRule = slideRule,
       _presenter = presenter,
       _codec = codec;

  final IRandomSource _random;
  final IScoringPolicy<MergeState> _scoring;
  final ISlideMergeRule<NumberTile> _slideRule;
  final ITopology _topology;
  final int _radius;
  final IVariantPresenter<MergeMove, MergeState> _presenter;
  final IStateCodec<MergeState> _codec;
  final int _fourPerHundred;

  @override
  String get gameId => 'hexa-merge';

  @override
  String get nameKey => 'gameMerge';

  @override
  String get rulesKey => 'homeMergeDescription';

  @override
  bool get hasLevels => false;

  @override
  bool get savesGames => true;

  @override
  IPlayableSession startSession(String levelDocument, int seed) {
    final factory = HexaMergeFactory(
      seed,
      _random,
      _topology,
      _radius,
      _scoring,
      _slideRule,
      fourPerHundred: _fourPerHundred,
    );
    final assembled = const GameAssembler().newGame(factory);
    return GameSession<NumberTile, MergeMove, MergeState>(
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
    final factory = HexaMergeFactory(
      state.sourceCursor,
      _random,
      _topology,
      _radius,
      _scoring,
      _slideRule,
      fourPerHundred: _fourPerHundred,
    );
    final assembled = const GameAssembler().resumeGame(factory, state);
    return GameSession<NumberTile, MergeMove, MergeState>(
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
