import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../theme/onix_motion.dart';

/// How far the stage is from its place [p] (0 to 1) into a short damped
/// shake (3 px, from the prototype): the combo of Lines and a swipe that
/// moves nothing.
Offset stageShakeAt(double p) {
  if (p < 0 || p >= 1) {
    return Offset.zero;
  }
  final a = OnixMotion.shakeAmp * (1 - p);
  return Offset(
    a * math.sin(p * math.pi * 7),
    a * .6 * math.cos(p * math.pi * 9),
  );
}
