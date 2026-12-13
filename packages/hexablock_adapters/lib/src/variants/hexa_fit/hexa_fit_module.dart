import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import '../../levels/level_mapper.dart';
import '../level_presenter.dart';
import 'fit_level_mapper.dart';
import 'fit_state_mapper.dart';

/// Hexa Fit variant module in layer 3 (C-20, NFR-01, FR-16, FR-40, FIT-3,
/// RANK-1).
class HexaFitModule implements IVariantModule {
  /// Creates the Hexa Fit module.
  HexaFitModule(
    FitLevelMapper levelMapper,
    IClock clock,
    ILevelPresenter<FitLevel, FitMove, FitState> presenter, {
    this._levels = const LevelMapper(),
  }) : _levelMapper = levelMapper,
       _clock = clock,
       _presenter = presenter;

  final FitLevelMapper _levelMapper;
  final IClock _clock;
  final ILevelPresenter<FitLevel, FitMove, FitState> _presenter;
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
  bool get savesGames => true;

  @override
  IPlayableSession startSession(String levelDocument, int seed) {
    final dto = _levels.parse(levelDocument);
    final level = _levelMapper.levelIn(dto);
    final codec = FitStateMapper(_levelMapper.topologyIn(dto));
    final factory = HexaFitFactory(level, _clock);
    final assembled = const GameAssembler().newGame(factory);
    return GameSession<int, FitMove, FitState>(
      gameId,
      dto.levelId,
      assembled.engine,
      assembled.capabilities,
      assembled.progressModel,
      _presenter.forLevel(level),
      _sessionCodec(codec, assembled.capabilities),
      dto.number,
    );
  }

  @override
  IPlayableSession resumeSession(SavedGame saved, [String levelDocument = '']) {
    final dto = _levels.parse(levelDocument);
    final level = _levelMapper.levelIn(dto);
    final codec = FitStateMapper(_levelMapper.topologyIn(dto));
    final decoded = codec.decodeSession(saved.payload);
    final factory = HexaFitFactory.resumed(
      level,
      _clock,
      elapsed: decoded.elapsed,
      past: decoded.past,
      future: decoded.future,
    );
    final assembled = const GameAssembler().resumeGame(factory, decoded.state);
    return GameSession<int, FitMove, FitState>(
      gameId,
      dto.levelId,
      assembled.engine,
      assembled.capabilities,
      assembled.progressModel,
      _presenter.forLevel(level),
      _sessionCodec(codec, assembled.capabilities),
      dto.number,
    );
  }

  // The session saves, with the state, the time and the undo and redo stacks
  // of the game that was assembled.
  static FitSessionCodec _sessionCodec(
    FitStateMapper mapper,
    CapabilitySet capabilities,
  ) => switch ((capabilities.redoable, capabilities.timer)) {
    (
      final RedoableSnapshotHistory<FitState, FitSnapshot> history,
      final GameStopwatch<FitState> stopwatch,
    ) =>
      FitSessionCodec(mapper, history, stopwatch),
    _ => throw StateError('Hexa Fit needs its history and its stopwatch'),
  };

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
      FitLevelProgress.outranks(candidate, best);
}

/// The codec of one Fit session: it saves, with the state, the time and the
/// undo and redo stacks of the game (FR-16, FIT-5).
class FitSessionCodec implements IStateCodec<FitState> {
  /// The codec over [mapper] of the game with [history] and [stopwatch].
  const FitSessionCodec(
    FitStateMapper mapper,
    RedoableSnapshotHistory<FitState, FitSnapshot> history,
    GameStopwatch<FitState> stopwatch,
  ) : _mapper = mapper,
      _history = history,
      _stopwatch = stopwatch;

  final FitStateMapper _mapper;
  final RedoableSnapshotHistory<FitState, FitSnapshot> _history;
  final GameStopwatch<FitState> _stopwatch;

  @override
  String encode(FitState state) => _mapper.encodeSession(
    state,
    elapsed: _stopwatch.elapsed,
    past: _history.past,
    future: _history.future,
  );

  @override
  FitState decode(String payload) => _mapper.decode(payload);
}
