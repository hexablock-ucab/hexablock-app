import '../theme/onix_motion.dart';
import 'motion_cue.dart';

/// How a piece coming into the tray looks at one moment.
typedef EntryLook = ({double scale, double opacity});

/// The way new pieces come into the tray when it refills (spec §8,
/// `bandeja.rellenar`): each grows from nothing in 220 ms (easeOutBack),
/// 90 ms after the one before it, and shows twice as fast as it grows. With
/// [reduced] motion they all fade in at once.
class TrayEntry {
  /// The entry of [count] pieces.
  const TrayEntry(this.count, {this.reduced = false});

  /// How many pieces come in.
  final int count;

  /// Whether the player asked for reduced motion.
  final bool reduced;

  /// How long the whole entry plays.
  Duration get duration => reduced
      ? OnixMotion.reducedTrayIn
      : OnixMotion.trayIn + OnixMotion.trayStagger * (count - 1);

  /// Each piece that starts to come in, in order.
  List<MotionCue> get cues => [
    for (var order = 0; order < count; order++)
      (
        at: reduced ? Duration.zero : OnixMotion.trayStagger * order,
        kind: CueKind.pieceEnters,
        cells: const [],
        level: 0,
        fill: '',
        step: order,
        amount: 1,
      ),
  ];

  /// How the piece that comes in [order]th (from 0) looks [at] the time
  /// since the entry started.
  EntryLook lookAt(Duration at, int order) {
    if (reduced) {
      final p = at.inMicroseconds / OnixMotion.reducedTrayIn.inMicroseconds;
      return (scale: 1, opacity: p.clamp(0.0, 1.0));
    }
    final since = at - OnixMotion.trayStagger * order;
    final p = (since.inMicroseconds / OnixMotion.trayIn.inMicroseconds).clamp(
      0.0,
      1.0,
    );
    final scale = OnixMotion.easeOutBack.transform(p);
    return (scale: scale, opacity: (2 * scale).clamp(0.0, 1.0));
  }
}
