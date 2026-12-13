import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../../platform/game_feedback.dart';
import '../../rendering/board_renderer.dart';
import '../fit_motion.dart';
import '../merge_slide.dart';
import '../motion_cue.dart';
import '../stack_cascade.dart';

/// A piece just dropped, as the animators of a drop read it.
class DropShown {
  /// The piece of color [fill] dropped on [placed]; [before] is the board a
  /// stack cascade starts from and [withPiece] the board with the piece on
  /// it, each null where the game has none.
  const DropShown(
    BoardView? before,
    BoardView? withPiece,
    List<List<int>> placed,
    String fill,
  ) : _before = before,
      _withPiece = withPiece,
      _placed = placed,
      _fill = fill;

  final BoardView? _before;
  final BoardView? _withPiece;
  final List<List<int>> _placed;
  final String _fill;

  /// The board before the drop, with the stack on its cell, or null.
  BoardView? get before => _before;

  /// The board with the piece on it, or null.
  BoardView? get withPiece => _withPiece;

  /// The cells of the piece.
  List<List<int>> get placed => _placed;

  /// The color of the piece.
  String get fill => _fill;
}

/// The sheen over a placed piece and how far it has crossed it.
typedef SheenFrame = ({List<List<int>> cells, String fill, double progress});

/// What the animators draw over the stage in one frame.
class StageFrame {
  BoardView? _board;
  StackFrame? _stack;
  MergeFrame? _merge;
  SheenFrame? _sheen;
  FitWave? _wave;
  Duration _waveAt = Duration.zero;
  Offset? _shake;

  /// The board drawn instead of the one at rest, or null.
  BoardView? get board => _board;

  /// The tiles drawn apart from the board, or null.
  StackFrame? get stack => _stack;

  /// The frame of a swipe, or null.
  MergeFrame? get merge => _merge;

  /// The sheen over a placed piece, or null.
  SheenFrame? get sheen => _sheen;

  /// The wave of a completed figure, or null.
  FitWave? get wave => _wave;

  /// How long [wave] has played.
  Duration get waveAt => _waveAt;

  /// How far the stage shakes, or null.
  Offset? get shake => _shake;

  /// Draws [tiles] apart from their board.
  void drawTiles(StackFrame tiles) {
    _stack = tiles;
    _board = tiles.board;
  }

  /// Draws the swipe at [frame].
  void drawSwipe(MergeFrame frame) {
    _merge = frame;
    _board ??= frame.board;
  }

  /// Draws [sheen] over its piece.
  void drawSheen(SheenFrame sheen) => _sheen = sheen;

  /// Draws [wave], which has played for [at].
  void drawWave(FitWave wave, Duration at) {
    _wave = wave;
    _waveAt = at;
  }

  /// Moves the stage by [offset].
  void shakeBy(Offset offset) => _shake = offset;
}

/// What the game screen lends to an animator.
abstract interface class IAnimationHost {
  /// The provider of its tickers.
  TickerProvider get vsync;

  /// The context of the screen.
  BuildContext get screenContext;

  /// Whether the screen is still there.
  bool get isShown;

  /// Whether the player asked for no motion.
  bool get reducedMotion;

  /// The game now, or null.
  SessionView? get gameView;

  /// The cells of the game.
  ITopology get topology;

  /// The renderer of the stage, or null before its first build.
  IBoardRenderer? get board;

  /// What the last move reported.
  List<Effect> get effects;

  /// The points of the move not shown yet.
  int get gained;

  /// The number of the move that plays.
  int get move;

  /// The streak that sounds.
  int get streak;

  /// The color of [fill].
  Color colorOf(String fill);

  /// [onStage] on the layer of particles.
  Offset onLayer(Offset onStage);

  /// Throws the particles of a tile that leaves [at].
  void burst(Offset at, Color color, {int count, double speed, bool withIvory});

  /// Throws the sparks of a great merge.
  void sparks(Offset at, double radius, Color color);

  /// Floats [text] over [at].
  void floatText(Offset at, String text, {double size, Color color});

  /// Adds to the header what it held back of [move].
  void addToFigures(int move, {int points, int goals});

  /// Lets the header show all that [move] gave.
  void releaseFigures(int move);

  /// Sends an orb to the header and runs [then] when it arrives.
  Future<void> sendOrb(
    Offset from,
    Color color,
    VoidCallback then, {
    Duration time,
  });

  /// Makes the refill and the end of the game wait for [orb].
  void waitFor(Future<void> orb);

  /// Sound and vibration of [moment].
  void feel(GameMoment moment, {int step = 0, int note = 0, int streak = 1});

  /// Lets the notice of the move show.
  void showNotice();

  /// Waits [time] of motion.
  Future<void> pause(Duration time);

  /// Changes something drawn and repaints.
  void redraw(VoidCallback change);

  /// Plays [length] on [controller], giving each cue to [onCue] in its moment.
  Future<void> play(
    AnimationController controller,
    Duration length,
    List<MotionCue> cues,
    ValueChanged<MotionCue> onCue,
  );
}

/// The kinds of motion of the game: the composition root registers them.
abstract interface class IAnimatorCatalog {
  /// One animator of each kind over the screen that is [host], in the order
  /// they play after a drop.
  List<EffectAnimator> animatorsFor(IAnimationHost host);
}

/// One kind of motion a move can start (Strategy). The screen runs the ones
/// the composition root registers, so a new mechanic brings its animator and
/// does not edit the screen.
abstract class EffectAnimator {
  /// The animator over the screen that is [host].
  EffectAnimator(this.host);

  /// What the screen lends.
  final IAnimationHost host;

  /// What changes what it draws.
  List<Listenable> get motion;

  /// Plays what a dropped piece started; nothing when it does not apply.
  Future<void> afterDrop(DropShown drop) async {}

  /// Whether it plays the swipe that reported [effects].
  bool playsSwipe(List<Effect> effects) => false;

  /// Plays that swipe from [before] to [after]; false when it was cut short.
  Future<bool> playSwipe(BoardView before, BoardView after) async => true;

  /// Whether a swipe of its own is playing.
  bool get isSwiping => false;

  /// Ends when what it left playing has passed.
  Future<void> get settled => Future.value();

  /// Adds what it draws now.
  void paint(StageFrame frame) {}

  /// What it puts over the stage, whose labels go at [labelY], or null.
  Widget? overlay(double labelY) => null;

  /// Ends at once a swipe that plays, so the next starts.
  void finishNow() {}

  /// Forgets everything: the game it belonged to is over.
  void stop();

  /// Frees its controllers.
  void dispose();

  /// A controller of the screen's tickers.
  AnimationController controller([Duration? duration]) => AnimationController(
    vsync: host.vsync,
    animationBehavior: AnimationBehavior.preserve,
    duration: duration,
  );
}
