import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// A game the screen can play before the game session of E2 exists.
///
/// Scaffolding: it does what `GameSession` will do for the game screen (a
/// neutral view, intents, undo, redo, pause) over an assembled engine and
/// the variant's presenter. When `GameSession` and `GameViewModel` arrive,
/// the screen moves to them and this class goes away.
abstract interface class PreviewGame {
  /// What the screen draws.
  SessionView get view;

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
  ) : _engine = assembled.engine,
      _capabilities = assembled.capabilities,
      _presenter = presenter {
    _engine.addListener(this);
  }

  final GameEngine<TCell, TMove, TState> _engine;
  final CapabilitySet _capabilities;
  final IVariantPresenter<TMove, TState> _presenter;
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
    );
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
