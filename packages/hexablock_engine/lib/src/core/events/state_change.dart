import '../errors/invalid_value_error.dart';
import '../phases/phase_kind.dart';
import 'change_cause.dart';
import 'game_event.dart';

/// One notification of the engine: the state before and after, why it
/// changed, the variant events, the phase after, and the translation key of
/// a rejected move (C-19c, FIT-5, FR-45, FR-41).
///
/// Listeners decide on [cause] and [phase], never on the class of an event.
class StateChange<TState> {
  /// Creates the change: [rejection] is non-empty exactly when [cause] is
  /// [ChangeCause.moveRejected] (check `state-change-rejection`).
  StateChange({
    required this._before,
    required this._after,
    required ChangeCause cause,
    required List<GameEvent> events,
    required this._phase,
    required String rejection,
  }) : _cause = cause,
       _events = List.unmodifiable(events),
       _rejection = rejection {
    if ((cause == ChangeCause.moveRejected) == rejection.isEmpty) {
      throw InvalidValueError(
        'a ${cause.name} change cannot have the rejection "$rejection"',
        'state-change-rejection',
      );
    }
  }

  final TState _before;
  final TState _after;
  final ChangeCause _cause;
  final List<GameEvent> _events;
  final PhaseKind _phase;
  final String _rejection;

  /// The state before the change.
  TState get before => _before;

  /// The state after the change.
  TState get after => _after;

  /// Why the engine notified.
  ChangeCause get cause => _cause;

  /// The variant events, in the order they happened.
  List<GameEvent> get events => _events;

  /// The phase after the change.
  PhaseKind get phase => _phase;

  /// The translation key of a rejected move; empty otherwise.
  String get rejection => _rejection;

  @override
  String toString() =>
      'StateChange(${_cause.name}, ${_phase.name}, $_events, "$_rejection")';
}
