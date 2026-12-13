import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

/// The time the HUD shows between two moves. The game counts it (FIT-5) and
/// reports it with each change; this clock goes on from there only while the
/// game says its time runs, so it never counts before the first move.
class HudClock {
  /// A clock at zero that measures with [since].
  HudClock([Stopwatch? since]) : _since = since ?? Stopwatch();

  final Stopwatch _since;

  /// The seconds the game had counted when [_since] was at zero.
  int _counted = 0;

  /// The time played, in whole seconds.
  int get seconds => _counted + _since.elapsed.inSeconds;

  /// Whether it counts now.
  bool get isRunning => _since.isRunning;

  /// Starts over with the time of [view], a game that opens.
  void open(SessionView? view) {
    _since
      ..stop()
      ..reset();
    _counted = 0;
    if (view != null) {
      follow(view);
    }
  }

  /// Follows the game to [view]: its time is the true one when it is ahead,
  /// and the last word once the game is over.
  void follow(SessionView view) {
    final isOver = view.phase == PhaseKind.won || view.phase == PhaseKind.lost;
    if (isOver || view.elapsedSeconds > seconds) {
      _counted = view.elapsedSeconds;
      _since.reset();
    }
    view.isTimeRunning ? _since.start() : _since.stop();
  }
}
