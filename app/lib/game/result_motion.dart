import '../theme/onix_motion.dart';

/// The reveal of the result sheet (spec §7.6, §8 `fin.ganar`): 300 ms after
/// it opens the stars earned light one after another, each growing with a
/// bounce, while the score counts up. With reduced motion each star lights
/// in its turn without growing and the score is there from the start.
class ResultMotion {
  /// The reveal of [stars] earned stars.
  ResultMotion(this._stars, {this._reduced = false});

  final int _stars;
  final bool _reduced;

  /// How many sparks leave a star when it lights.
  static const int sparks = 6;

  /// When star [index] lights, from the opening of the sheet.
  Duration startOf(int index) =>
      OnixMotion.winDelay + OnixMotion.starStagger * index;

  /// How long the whole reveal plays.
  Duration get duration {
    final counted = OnixMotion.winDelay + OnixMotion.scoreCount;
    final lit = _stars == 0
        ? Duration.zero
        : startOf(_stars - 1) + OnixMotion.starSpark;
    return lit > counted ? lit : counted;
  }

  /// Whether star [index] is lit [at] a time of the reveal.
  bool isLit(int index, Duration at) => index < _stars && at >= startOf(index);

  /// The scale of star [index] [at] a time of the reveal: 0 to 1.15 at 70 %
  /// of its time and back to 1; an empty star does not move.
  double scaleOf(int index, Duration at) {
    if (_reduced || !isLit(index, at)) {
      return 1;
    }
    final p = _progress(at - startOf(index), OnixMotion.starIn);
    if (p >= 1) {
      return 1;
    }
    final e = OnixMotion.easeOutBack.transform(p);
    return e < .7 ? 1.15 * e / .7 : 1.15 - .15 * (e - .7) / .3;
  }

  /// How far the sparks of star [index] have burnt [at] a time of the
  /// reveal, 0 to 1; 1 when it has none.
  double sparkOf(int index, Duration at) => _reduced || !isLit(index, at)
      ? 1
      : _progress(at - startOf(index), OnixMotion.starSpark);

  /// The number shown [at] a time of the reveal while it counts to [score].
  int countOf(int score, Duration at) {
    if (_reduced) {
      return score;
    }
    final p = _progress(at - OnixMotion.winDelay, OnixMotion.scoreCount);
    return (score * OnixMotion.easeOutCubic.transform(p)).round();
  }

  static double _progress(Duration elapsed, Duration length) =>
      (elapsed.inMicroseconds / length.inMicroseconds).clamp(0.0, 1.0);
}
