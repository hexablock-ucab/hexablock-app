import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// A level game the home screen can open: its number of levels, the hint of
/// its level select and how to start a level (scaffolding until E2).
typedef PreviewLevels = ({
  int levelCount,
  String hintKey,
  Future<PreviewGame> Function(int level) open,
});

/// A game the screen can play before the game session of E2 exists.
///
/// Scaffolding: it does what `GameSession` will do for the game screen (a
/// neutral view, intents, undo, redo, pause) over an assembled engine and
/// the variant's presenter. When `GameSession` and `GameViewModel` arrive,
/// the screen moves to them and this class goes away.
abstract interface class PreviewGame {
  /// What the screen draws.
  SessionView get view;

  /// The stars of a won level (FIT-3, SORT-7); 0 while the level is not won.
  int get starsEarned;

  /// Plays [intent]; false when the variant does not understand it or the
  /// rules refuse it.
  bool submit(PlayerIntent intent);

  /// Undoes the last move, when the variant can.
  void undo();

  /// Redoes the last undone move, when the variant can.
  void redo();

  /// Pauses the game.
  void pause();

  /// Resumes the game.
  void resume();

  /// Calls [listener] after every change.
  void addListener(void Function() listener);

  /// Stops calling [listener].
  void removeListener(void Function() listener);
}

/// A [PreviewGame] over one variant's engine and presenter.
class EnginePreviewGame<TCell, TMove, TState>
    implements PreviewGame, IStateListener<TState> {
  /// The game [assembled] by the engine, shown through [presenter].
  EnginePreviewGame(
    AssembledGame<TCell, TMove, TState> assembled,
    IVariantPresenter<TMove, TState> presenter,
    IClock clock,
  ) : _engine = assembled.engine,
      _capabilities = assembled.capabilities,
      _progress = assembled.progressModel,
      _presenter = presenter,
      _clock = clock {
    _engine.addListener(this);
  }

  final GameEngine<TCell, TMove, TState> _engine;
  final CapabilitySet _capabilities;
  final IProgressModel _progress;
  final IVariantPresenter<TMove, TState> _presenter;
  final IClock _clock;
  final List<void Function()> _listeners = [];

  @override
  SessionView get view {
    final base = _presenter.present(_engine.state, _engine.phase);
    return SessionView(
      base.board,
      base.tray,
      base.stats,
      base.phase,
      _engine.phase == PhaseKind.paused && _capabilities.hidesBoardWhilePaused,
      _capabilities.canUndo,
      _capabilities.canRedo,
      _capabilities.elapsedSeconds,
      base.trayUse,
      base.hintKeys,
    );
  }

  @override
  int get starsEarned {
    var outcome = _engine.outcome;
    if (_capabilities.isTimed) {
      outcome = outcome.withSeconds(_capabilities.elapsedSeconds);
    }
    if (!_progress.earnsResult(outcome)) {
      return 0;
    }
    return _progress.resultOf(outcome, _clock.now).stats['stars'] ?? 0;
  }

  @override
  bool submit(PlayerIntent intent) =>
      _presenter.understands(intent) &&
      _engine.submit(_presenter.toMove(intent, _engine.state));

  @override
  void undo() => _capabilities.undo();

  @override
  void redo() => _capabilities.redo();

  @override
  void pause() => _engine.pause();

  @override
  void resume() => _engine.resume();

  @override
  void addListener(void Function() listener) => _listeners.add(listener);

  @override
  void removeListener(void Function() listener) => _listeners.remove(listener);

  @override
  void onStateChanged(StateChange<TState> change) {
    for (final listener in List.of(_listeners)) {
      listener();
    }
  }
}
