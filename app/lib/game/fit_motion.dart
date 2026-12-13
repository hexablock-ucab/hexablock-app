import 'dart:math' as math;

import '../theme/onix_motion.dart';
import 'motion_cue.dart';

/// One cell of the completed Fit figure at one moment: raised [lift] px and
/// lit by [light] (0 to 1).
typedef WaveCell = ({double lift, double light});

/// The small motions of Hexa Fit (spec §7.4): the turn of a tray piece and
/// the sheen across a placed piece. Times and curves come from [OnixMotion].
abstract final class FitMotion {
  /// How long a turn plays.
  static const turnLength = OnixMotion.fRot;

  /// How long the sheen takes to cross a placed piece.
  static const sheenLength = OnixMotion.fSheen;

  /// The extra angle in degrees of a piece [at] its own time after it
  /// turned: it starts 60° back and eases to 0 (easeOutCubic).
  static double turnAt(Duration at, {required bool clockwise}) {
    final p = (at.inMicroseconds / turnLength.inMicroseconds).clamp(0.0, 1.0);
    final left = 1 - OnixMotion.easeOutCubic.transform(p);
    return (clockwise ? -60 : 60) * left;
  }

  /// Where the sheen band is [at] its own time, 0 to 1 (easeInOutCubic).
  static double sheenAt(Duration at) => OnixMotion.easeInOutCubic.transform(
    (at.inMicroseconds / sheenLength.inMicroseconds).clamp(0.0, 1.0),
  );
}

/// The wave of a completed Fit figure (spec §7.4): after 150 ms, column by
/// column from the left, 30 ms apart, each cell rises 6 px and lights,
/// following sin(π·e) over 220 ms easeOutCubic. With [reduced] motion the
/// whole figure only lights for 200 ms.
class FitWave {
  /// The wave over [cells], whose screen x is [xOf].
  FitWave(
    List<List<int>> cells,
    double Function(List<int> cell) xOf, {
    this.reduced = false,
  }) {
    final columns = {for (final cell in cells) xOf(cell).round()}.toList()
      ..sort();
    for (final cell in cells) {
      _column[_key(cell)] = columns.indexOf(xOf(cell).round());
    }
    final last = reduced ? 0 : math.max(0, columns.length - 1);
    _duration =
        OnixMotion.fWaitWin +
        (reduced
            ? OnixMotion.fReducedWave
            : OnixMotion.fWaveStep * last + OnixMotion.fWaveCell);
    _cues = [
      if (!reduced)
        for (var i = 0; i < columns.length; i++)
          (
            at: OnixMotion.fWaitWin + OnixMotion.fWaveStep * i,
            kind: CueKind.columnRises,
            cells: const [],
            level: 0,
            fill: '',
            step: i,
            amount: 1,
          ),
    ];
  }

  /// Whether the player asked for reduced motion.
  final bool reduced;

  final Map<String, int> _column = {};

  late final Duration _duration;

  /// How long the wave plays, its first wait included.
  Duration get duration => _duration;

  late final List<MotionCue> _cues;

  /// The moment each column starts to rise; none with reduced motion.
  List<MotionCue> get cues => _cues;

  /// The [cell] [at] the wave's own time; still for a cell not in it.
  WaveCell cellAt(List<int> cell, Duration at) {
    final column = _column[_key(cell)];
    if (column == null) {
      return (lift: 0, light: 0);
    }
    final t = at - OnixMotion.fWaitWin;
    if (reduced) {
      final p = (t.inMicroseconds / OnixMotion.fReducedWave.inMicroseconds)
          .clamp(0.0, 1.0);
      return (lift: 0, light: math.sin(math.pi * p));
    }
    final start = OnixMotion.fWaveStep * column;
    final p = ((t - start).inMicroseconds / OnixMotion.fWaveCell.inMicroseconds)
        .clamp(0.0, 1.0);
    final s = math.sin(math.pi * OnixMotion.easeOutCubic.transform(p));
    return (lift: OnixMotion.fWaveLift * s, light: s);
  }

  static String _key(List<int> cell) => cell.join(',');
}
