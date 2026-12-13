import 'dart:math' as math;

import '../theme/onix_motion.dart';

/// The hand of the idle hint at one time: how far it has [carried] the piece
/// (0 to 1), its [scale] and [opacity], those of the piece it carries
/// ([ghost]) and of the mark of the [target], and how far the [ripple] of its
/// press has spread (0 to 1), or -1 without one.
typedef HintFrame = ({
  double carried,
  double scale,
  double opacity,
  double ghost,
  double target,
  double ripple,
});

/// One showing of the idle hint (FR-70, spec §13): up to three cycles in which
/// a hand takes a piece to where it fits. With reduced motion the hand stays
/// on the piece and everything fades in and out.
class HintMotion {
  /// The motion; [reduced] when the player asked for reduced motion.
  const HintMotion({this.reduced = false});

  /// Whether the player asked for reduced motion.
  final bool reduced;

  /// How long a showing lasts.
  Duration get duration =>
      (OnixMotion.hintCycle + OnixMotion.hintGap) * OnixMotion.hintMax -
      OnixMotion.hintGap;

  /// The hand at [t] of the showing, or null between two cycles.
  HintFrame? frameAt(Duration t) {
    final period = OnixMotion.hintCycle + OnixMotion.hintGap;
    var at = t;
    while (at >= period) {
      at -= period;
    }
    if (at > OnixMotion.hintCycle || t > duration) {
      return null;
    }
    return reduced ? _still(at) : _moving(at);
  }

  static HintFrame _still(Duration at) {
    final left = OnixMotion.hintCycle - at;
    final shown = math.min(
      1.0,
      _part(at < left ? at : left, Duration.zero, OnixMotion.reducedHintFade),
    );
    return (
      carried: 0,
      scale: 1,
      opacity: shown,
      ghost: 0,
      target: shown,
      ripple: -1,
    );
  }

  static HintFrame _moving(Duration at) {
    const pressAt = OnixMotion.hintIn;
    final carryAt = pressAt + OnixMotion.hintPress;
    final releaseAt = carryAt + OnixMotion.hintCarry;
    final leaveAt = releaseAt + OnixMotion.hintRelease;
    if (at < pressAt) {
      final p = _out(_part(at, Duration.zero, pressAt));
      return _frame(scale: 1.1 - .1 * p, opacity: p);
    }
    if (at < carryAt) {
      final p = _part(at, pressAt, OnixMotion.hintPress);
      return _frame(scale: 1 - _press * _out(p), ghost: p, ripple: p);
    }
    if (at < releaseAt) {
      final p = OnixMotion.easeInOutCubic.transform(
        _part(at, carryAt, OnixMotion.hintCarry),
      );
      return _frame(
        carried: p,
        scale: 1 - _press,
        ghost: 1,
        target: ((p - _targetFrom) / (1 - _targetFrom)).clamp(0, 1),
      );
    }
    if (at < leaveAt) {
      final p = _part(at, releaseAt, OnixMotion.hintRelease);
      return _frame(
        carried: 1,
        scale: 1 - _press + _press * _out(p),
        ghost: 1 - p,
        target: 1,
      );
    }
    final p = _out(_part(at, leaveAt, OnixMotion.hintLeave));
    return _frame(carried: 1, opacity: 1 - p, target: 1 - p);
  }

  /// How much smaller the hand is while it presses.
  static const double _press = .08;

  /// The part of the way from which the target shows.
  static const double _targetFrom = .7;

  static HintFrame _frame({
    double carried = 0,
    double scale = 1,
    double opacity = 1,
    double ghost = 0,
    double target = 0,
    double ripple = -1,
  }) => (
    carried: carried,
    scale: scale,
    opacity: opacity,
    ghost: ghost,
    target: target,
    ripple: ripple,
  );

  static double _out(double p) => OnixMotion.easeOutCubic.transform(p);

  static double _part(Duration at, Duration from, Duration length) =>
      ((at - from).inMicroseconds / length.inMicroseconds).clamp(0, 1);
}
