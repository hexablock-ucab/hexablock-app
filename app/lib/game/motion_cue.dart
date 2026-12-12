/// What happens at one moment of a motion that something else answers: the
/// effects layer, the vibration or the sound. One motion says when; who
/// listens decides how.
enum CueKind {
  /// A tile of a transfer lands on its stack.
  tileLands,

  /// A tile of a removed block starts to leave.
  tileLeaves,

  /// The whole block has left.
  blockGone,

  /// The completed lines light up, after the pause of a combo.
  linesStruck,

  /// A cell of a completed line starts to leave.
  cellLeaves,

  /// The cells at one distance of the placed piece start to leave.
  ringLeaves,

  /// Every completed line has left.
  linesGone,

  /// Two tiles become one.
  tileMerges,

  /// The last merge of a swipe has played.
  tilesMerged,

  /// The new tile of a swipe appears.
  tileSpawns,

  /// A new piece starts to come into the tray.
  pieceEnters,

  /// A column of a completed figure starts to rise.
  columnRises,
}

/// A cue of a motion, [at] a time from its start, on the [cells] it is
/// about: at [level] of a stack, in the color of [fill], the [step]-th of
/// its run, and the [amount] it counts (tiles, lines or the merged value).
typedef MotionCue = ({
  Duration at,
  CueKind kind,
  List<List<int>> cells,
  int level,
  String fill,
  int step,
  int amount,
});

/// Gives the cues of a motion once each, as its time passes.
class CueTrack {
  /// A track of [cues], in any order.
  CueTrack(Iterable<MotionCue> cues)
    : _cues = [...cues]..sort((a, b) => a.at.compareTo(b.at));

  final List<MotionCue> _cues;
  int _next = 0;

  /// The cues up to [now] that were not given yet, oldest first.
  Iterable<MotionCue> upTo(Duration now) sync* {
    while (_next < _cues.length && _cues[_next].at <= now) {
      yield _cues[_next++];
    }
  }
}
