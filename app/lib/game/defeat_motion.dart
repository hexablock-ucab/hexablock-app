import 'dart:math' as math;

import '../theme/onix_motion.dart';

/// The timeline of a lost game (spec §7.6): the tiles go dark from the centre
/// out, the message comes in, the tray goes dark last and the sheet rises.
class DefeatMotion {
  /// The timeline; with [reduced] motion everything darkens at once.
  const DefeatMotion({this._reduced = false});

  final bool _reduced;

  /// When the sheet rises, which is when the sequence ends.
  Duration get length =>
      _reduced ? OnixMotion.loseSheetReduced : OnixMotion.loseSheet;

  /// When the tiles start to go dark, with the sound of the loss.
  Duration get darkensAt =>
      _reduced ? OnixMotion.loseOffReduced : OnixMotion.loseOff;

  /// Whether the message rises as it appears.
  bool get rises => !_reduced;

  /// Whether a tap [elapsed] into the sequence skips to the end: the first
  /// ones are ignored, because they belong to the last move.
  bool skippableAt(Duration elapsed) => elapsed >= OnixMotion.loseTapGuard;

  /// How dark the tile on the cell at [position] is, 0 to 1.
  double spentAt(Duration elapsed, List<int> position) {
    if (_reduced) {
      return _ease(elapsed, darkensAt, OnixMotion.loseCellReduced);
    }
    final q = position[0];
    final r = position[1];
    final steps = math.max(q.abs(), math.max(r.abs(), (q + r).abs()));
    return _ease(
      elapsed,
      darkensAt + OnixMotion.loseStep * steps,
      OnixMotion.loseCell,
    );
  }

  /// How far in the message is, 0 to 1.
  double messageAt(Duration elapsed) => OnixMotion.easeOutCubic.transform(
    _linear(
      elapsed,
      _reduced ? OnixMotion.loseMessageReduced : OnixMotion.loseMessage,
      _reduced ? OnixMotion.loseMessageInReduced : OnixMotion.loseMessageIn,
    ),
  );

  /// How dark the pieces left in the tray are, 0 to 1.
  double trayAt(Duration elapsed) => _reduced
      ? _ease(elapsed, darkensAt, OnixMotion.loseCellReduced)
      : _ease(elapsed, OnixMotion.loseTray, OnixMotion.loseCell);

  static double _linear(Duration elapsed, Duration start, Duration length) =>
      ((elapsed - start).inMicroseconds / length.inMicroseconds).clamp(0, 1);

  static double _ease(Duration elapsed, Duration start, Duration length) =>
      OnixMotion.easeInOutCubic.transform(_linear(elapsed, start, length));
}
