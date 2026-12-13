import 'package:flutter/animation.dart';

import '../theme/onix_motion.dart';

/// The timeline of the loading screen (spec §6.8): two columns come in from
/// the sides, the bar falls between them, the name appears and a sheen
/// crosses the mark.
class SplashMotion {
  /// The timeline; with [reduced] motion the mark and the name stand still.
  const SplashMotion({this._reduced = false});

  final bool _reduced;

  /// How far in the left column is, 0 to 1.
  double leftAt(Duration elapsed) => _in(
    elapsed,
    OnixMotion.splashLeft,
    OnixMotion.splashPiece,
    OnixMotion.easeOutCubic,
  );

  /// How far in the right column is, 0 to 1.
  double rightAt(Duration elapsed) => _in(
    elapsed,
    OnixMotion.splashRight,
    OnixMotion.splashPiece,
    OnixMotion.easeOutCubic,
  );

  /// How far down the bar is; it passes 1 a little before it rests.
  double barAt(Duration elapsed) => _in(
    elapsed,
    OnixMotion.splashBar,
    OnixMotion.splashBarIn,
    OnixMotion.easeOutBack,
  );

  /// How visible the name is, 0 to 1.
  double nameAt(Duration elapsed) => _in(
    elapsed,
    OnixMotion.splashName,
    OnixMotion.splashNameIn,
    OnixMotion.easeOutCubic,
  );

  /// How far across the mark the sheen is, or null while there is none.
  double? sheenAt(Duration elapsed) {
    if (_reduced) {
      return null;
    }
    final t = _linear(
      elapsed,
      OnixMotion.splashSheen,
      OnixMotion.splashSheenIn,
    );
    return t <= 0 || t >= 1 ? null : OnixMotion.easeInOutCubic.transform(t);
  }

  /// Whether the segments that say the app still loads are shown.
  bool waits(Duration elapsed, {required bool ready}) =>
      !ready && elapsed >= OnixMotion.splashSlow;

  /// How lit the segment [index] (0 to 2) is, 0 to 1.
  double segmentAt(Duration elapsed, int index) {
    final round = OnixMotion.splashSegments.inMicroseconds;
    final time = elapsed - OnixMotion.splashSegmentStep * index;
    final phase = (time.inMicroseconds % round) / round;
    // Lit at 30 % of the round, dark from 60 % on.
    return phase >= .6 ? 0 : 1 - (phase - .3).abs() / .3;
  }

  /// Whether the home screen takes over.
  bool isOver(Duration elapsed, {required bool ready}) =>
      ready && elapsed >= OnixMotion.splashEnd;

  double _in(Duration elapsed, Duration start, Duration length, Curve curve) =>
      _reduced ? 1 : curve.transform(_linear(elapsed, start, length));

  static double _linear(Duration elapsed, Duration start, Duration length) =>
      ((elapsed - start).inMicroseconds / length.inMicroseconds).clamp(0, 1);
}
