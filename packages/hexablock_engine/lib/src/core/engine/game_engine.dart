import '../board/board.dart';
import '../events/change_cause.dart';
import '../events/state_change.dart';
import '../events/state_listener.dart';
import '../phases/game_phase.dart';
import '../phases/phase_kind.dart';
import '../phases/playing_phase.dart';
import 'game_outcome.dart';
import 'game_rules.dart';
import 'restorable.dart';

/// The generic engine (C-19c): runs the same cycle for every move of every
/// variant and never asks which variant it runs (C-20).
///
/// Strategy context of [IGameRules], State context of [GamePhase] and the
/// Observer subject of [IStateListener] (a concrete subject without an
/// abstract one: there is one kind of subject). The state is the Memento
/// originator; [restore] replaces it for the undo history.
class GameEngine<TCell, TMove, TState> implements IRestorable<TState> {
  /// An engine over [rules] that starts in play with [initial].
  GameEngine(IGameRules<TCell, TMove, TState> rules, TState initial)
    : _rules = rules,
      _state = initial,
      _phase = const PlayingPhase();

  final IGameRules<TCell, TMove, TState> _rules;
  final List<IStateListener<TState>> _listeners = [];
  TState _state;
  GamePhase _phase;

  /// The current state.
  TState get state => _state;

  /// The name of the current phase.
  PhaseKind get phase => _phase.kind;

  /// The board of the current state.
  Board<TCell> get board => _rules.boardOf(_state);

  /// What the game measured so far.
  GameOutcome get outcome => _rules.outcomeOf(_state);

  /// Whether [move] would be accepted in the current phase and state, without
  /// applying it or notifying listeners (C-19c, C-20).
  bool accepts(TMove move) =>
      _phase.acceptsMoves && _rules.validate(_state, move).accepted;

  /// Runs the cycle for [move]: accept → validate → apply → resolve →
  /// evaluate → phase transition → notify; answers whether the move was
  /// accepted. A phase that accepts no move refuses it without notifying.
  bool submit(TMove move) {
    if (!_phase.acceptsMoves) {
      return false;
    }
    final validation = _rules.validate(_state, move);
    if (!validation.accepted) {
      _notify(_change(_state, ChangeCause.moveRejected, validation.reason));
      return false;
    }
    final before = _state;
    final resolution = _rules.resolve(_rules.apply(before, move));
    _phase = _phase.ended(_rules.evaluate(resolution.state));
    _state = resolution.state;
    _notify(
      StateChange(
        before: before,
        after: _state,
        cause: ChangeCause.moveApplied,
        events: resolution.events,
        phase: _phase.kind,
        rejection: '',
      ),
    );
    return true;
  }

  /// Pauses the game; notifies only when the phase changes.
  void pause() => _moveTo(_phase.paused(), ChangeCause.paused);

  /// Resumes the game; notifies only when the phase changes.
  void resume() => _moveTo(_phase.resumed(), ChangeCause.resumed);

  /// Replaces the state (undo, redo); accepted only while the phase accepts
  /// moves, because a paused or finished game cannot be rewound.
  @override
  void restore(TState state) {
    if (!_phase.acceptsMoves) {
      return;
    }
    final before = _state;
    _state = state;
    _notify(
      StateChange(
        before: before,
        after: state,
        cause: ChangeCause.restored,
        events: const [],
        phase: _phase.kind,
        rejection: '',
      ),
    );
  }

  /// Registers [listener] for every change of the game.
  void addListener(IStateListener<TState> listener) {
    _listeners.add(listener);
  }

  /// Stops notifying [listener].
  void removeListener(IStateListener<TState> listener) {
    _listeners.remove(listener);
  }

  void _moveTo(GamePhase next, ChangeCause cause) {
    if (next.kind == _phase.kind) {
      return;
    }
    _phase = next;
    _notify(_change(_state, cause, ''));
  }

  // A change that leaves the state as it is.
  StateChange<TState> _change(TState state, ChangeCause cause, String reason) =>
      StateChange(
        before: state,
        after: state,
        cause: cause,
        events: const [],
        phase: _phase.kind,
        rejection: reason,
      );

  // Over a copy, so a listener may add or remove listeners while notified.
  void _notify(StateChange<TState> change) {
    for (final listener in List.of(_listeners)) {
      listener.onStateChanged(change);
    }
  }
}
