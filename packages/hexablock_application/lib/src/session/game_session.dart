import 'package:hexablock_engine/hexablock_engine.dart';

import '../ports/output/session_listener.dart';
import '../ports/output/state_codec.dart';
import '../ports/output/variant_presenter.dart';
import '../variants/playable_session.dart';
import 'effect_kinds.dart';
import 'player_intent.dart';
import 'saved_game.dart';
import 'session_update.dart';
import 'session_view.dart';

/// The session of one typed game in layer 2 (C-20, C-21, C-22, FIT-3, FIT-6,
/// FR-16), written once for every variant.
///
/// Adapts [GameEngine] to the untyped [IPlayableSession], translates intents
/// and views via [IVariantPresenter], delegates capabilities to
/// [CapabilitySet] and progress decisions to [IProgressModel], and notifies
/// [ISessionListener] observers on every state change.
class GameSession<TCell, TMove, TState>
    implements IPlayableSession, IStateListener<TState> {
  /// Creates a session wrapping [engine], [capabilities], [progressModel],
  /// [presenter] and optional [codec].
  GameSession(
    String gameId,
    String levelId,
    GameEngine<TCell, TMove, TState> engine,
    CapabilitySet capabilities,
    IProgressModel progressModel,
    IVariantPresenter<TMove, TState> presenter, [
    IStateCodec<TState>? codec,
    this._levelNumber = 0,
  ]) : _gameId = gameId,
       _levelId = levelId,
       _engine = engine,
       _capabilities = capabilities,
       _progressModel = progressModel,
       _presenter = presenter,
       _codec = codec {
    _engine.addListener(this);
  }

  final String _gameId;
  final String _levelId;
  final int _levelNumber;
  final GameEngine<TCell, TMove, TState> _engine;
  final CapabilitySet _capabilities;
  final IProgressModel _progressModel;
  final IVariantPresenter<TMove, TState> _presenter;
  final IStateCodec<TState>? _codec;
  final List<ISessionListener> _listeners = [];
  bool _hasMoves = false;

  @override
  String get gameId => _gameId;

  @override
  String get levelId => _levelId;

  /// The outcome of the game, enriched with timer seconds when timed (FIT-3).
  GameOutcome get _outcome {
    final base = _engine.outcome;
    return _capabilities.isTimed
        ? base.withSeconds(_capabilities.elapsedSeconds)
        : base;
  }

  @override
  SessionView get view {
    final raw = _presenter.present(_engine.state, _engine.phase);
    final playing = _engine.phase == PhaseKind.playing;
    final hidden =
        _engine.phase == PhaseKind.paused &&
        _capabilities.hidesBoardWhilePaused;
    return SessionView(
      raw.board,
      raw.tray,
      raw.stats,
      _engine.phase,
      hidden,
      playing && _capabilities.canUndo,
      playing && _capabilities.canRedo,
      _capabilities.elapsedSeconds,
      raw.trayUse,
      raw.hintKeys,
      offersUndo: _capabilities.offersUndo,
      offersRedo: _capabilities.offersRedo,
      summary: raw.summary,
      traySlots: raw.traySlots,
      isTimeRunning: _capabilities.isTimeRunning,
      streak: raw.streak,
      levelNumber: _levelNumber,
    );
  }

  @override
  GameEnd get end => switch (_engine.phase) {
    PhaseKind.won => GameEnd.won,
    PhaseKind.lost => GameEnd.lost,
    _ => GameEnd.ongoing,
  };

  @override
  bool get isOver =>
      _engine.phase == PhaseKind.won || _engine.phase == PhaseKind.lost;

  @override
  bool get hasMoves => _hasMoves;

  @override
  bool get canBeSaved => _codec != null;

  @override
  bool get earnsResult => _progressModel.earnsResult(_outcome);

  @override
  GameResult resultAt(DateTime at) => _progressModel.resultOf(_outcome, at);

  @override
  bool beats(GameResult best) {
    final candidate = _progressModel.resultOf(_outcome, best.achievedAt);
    return _progressModel.isBetter(candidate, best);
  }

  @override
  bool undo() {
    if (_engine.phase != PhaseKind.playing) {
      return false;
    }
    return _capabilities.undo();
  }

  @override
  bool redo() {
    if (_engine.phase != PhaseKind.playing) {
      return false;
    }
    return _capabilities.redo();
  }

  @override
  bool submit(PlayerIntent intent) {
    if (!_presenter.understands(intent)) {
      return false;
    }
    final move = _presenter.toMove(intent, _engine.state);
    final accepted = _engine.submit(move);
    _hasMoves = _hasMoves || accepted;
    return accepted;
  }

  @override
  List<List<List<int>>> rowsFilledBy(List<List<int>> cells) =>
      _presenter.rowsFilledBy(_engine.state, cells);

  @override
  bool accepts(PlayerIntent intent) {
    if (!_presenter.understands(intent)) {
      return false;
    }
    return _engine.accepts(_presenter.toMove(intent, _engine.state));
  }

  @override
  void pause() => _engine.pause();

  @override
  void resume() => _engine.resume();

  @override
  SavedGame save() {
    final codec = _codec;
    if (codec == null) {
      throw StateError('game "$_gameId" does not support saving');
    }
    final payload = codec.encode(_engine.state);
    if (payload.isEmpty) {
      throw InvalidValueError(
        'saved game payload for "$_gameId" is empty',
        'saved-game-payload',
      );
    }
    return (gameId: _gameId, levelId: _levelId, payload: payload);
  }

  @override
  void addListener(ISessionListener listener) {
    _listeners.add(listener);
  }

  @override
  void onStateChanged(StateChange<TState> change) {
    final effects = <Effect>[
      for (final event in change.events)
        (
          kind: event.kind,
          cells: List<List<int>>.unmodifiable([
            for (final cell in event.cells)
              List<int>.unmodifiable([
                for (var i = 0; i < cell.dimension; i++) cell.component(i),
              ]),
          ]),
          amount: event.amount,
        ),
      if (change.cause == ChangeCause.moveApplied)
        (
          kind: EffectKind.moveApplied.id,
          cells: const <List<int>>[],
          amount: 0,
        ),
      if (change.cause == ChangeCause.restored)
        (
          kind: EffectKind.stateRestored.id,
          cells: const <List<int>>[],
          amount: 0,
        ),
      if (change.cause == ChangeCause.moveRejected)
        (
          kind: EffectKind.moveRejected.id,
          cells: const <List<int>>[],
          amount: 0,
        ),
      if (change.cause == ChangeCause.moveApplied &&
          change.phase == PhaseKind.won)
        (kind: EffectKind.gameWon.id, cells: const <List<int>>[], amount: 0),
      if (change.cause == ChangeCause.moveApplied &&
          change.phase == PhaseKind.lost)
        (kind: EffectKind.gameLost.id, cells: const <List<int>>[], amount: 0),
    ];
    final update = SessionUpdate(
      view,
      effects,
      change.rejection,
      _presenter.noticeOf(change.events, change.after),
    );
    for (final listener in List.of(_listeners)) {
      listener.onSessionUpdated(update);
    }
  }
}
