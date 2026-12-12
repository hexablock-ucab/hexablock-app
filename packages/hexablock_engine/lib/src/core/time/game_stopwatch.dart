import '../capabilities/timed.dart';
import '../errors/invalid_value_error.dart';
import '../events/change_cause.dart';
import '../events/state_change.dart';
import '../events/state_listener.dart';
import '../phases/phase_kind.dart';
import 'clock.dart';

/// The timer of a timed game (GoF Observer: concrete observer; FR-44,
/// FIT-5, FIT-6, FR-16, NFR-05).
///
/// It reads only the cause and the phase of each change: it starts on the
/// first `moveApplied`, pauses on `paused`, resumes on `resumed` and stops
/// for good when the phase is won or lost; it reports whole seconds,
/// truncated. Generic only because [IStateListener] is; it never reads the
/// state.
class GameStopwatch<TState> implements ITimed, IStateListener<TState> {
  /// A stopwatch that reads [clock]; it runs from the first move.
  GameStopwatch(this._clock);

  /// A stopwatch restored from a saved game with [elapsed] already counted
  /// (FR-16, FIT-5); refuses negative [elapsed] (check `stopwatch-elapsed`).
  /// When [started] is true (or [elapsed] > 0), it resumes counting at once.
  GameStopwatch.resumed(this._clock, Duration elapsed, {bool started = true})
    : _accumulated = elapsed {
    if (elapsed.isNegative) {
      throw InvalidValueError(
        'elapsed time cannot be negative',
        'stopwatch-elapsed',
      );
    }
    if (started || elapsed > Duration.zero) {
      _started = true;
      _startedAt = _clock.now;
    }
  }

  final IClock _clock;
  // Absent while the stopwatch is not running.
  DateTime? _startedAt;
  Duration _accumulated = Duration.zero;
  bool _started = false;
  bool _stopped = false;

  /// The time counted so far, not truncated: a saved game keeps all of it, so
  /// only the final total is truncated (FIT-5, FR-16).
  Duration get elapsed => _accumulated + _runningSpan();

  @override
  int get elapsedSeconds => elapsed.inSeconds;

  @override
  bool get isRunning => _startedAt != null;

  @override
  void onStateChanged(StateChange<TState> change) {
    switch (change.cause) {
      case ChangeCause.moveApplied when !_started:
        _started = true;
        _startedAt = _clock.now;
      case ChangeCause.paused:
        _halt();
      case ChangeCause.resumed when _started && !_stopped:
        _startedAt ??= _clock.now;
      default:
        break;
    }
    if (change.phase == PhaseKind.won || change.phase == PhaseKind.lost) {
      _halt();
      _stopped = true;
    }
  }

  Duration _runningSpan() {
    final startedAt = _startedAt;
    return startedAt == null ? Duration.zero : _clock.now.difference(startedAt);
  }

  void _halt() {
    _accumulated += _runningSpan();
    _startedAt = null;
  }
}
