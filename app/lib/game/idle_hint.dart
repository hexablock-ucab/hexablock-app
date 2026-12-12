import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../common/onix/onix_icons.dart';
import '../rendering/board_renderer.dart';
import '../rendering/onix/onix_colors.dart';
import '../screen_keys.dart';
import '../theme/onix_motion.dart';
import 'hint_motion.dart';
import 'hint_plan.dart';

/// The idle hint of a game (FR-70, spec §13): when the player makes no first
/// move for a while, a hand shows one. Any touch takes it away and it comes
/// back later; after the first move it never does. [HintLayer] draws it.
class IdleHint extends ChangeNotifier {
  /// A hint on the ticker of [vsync]. When its time comes it asks [plan] what
  /// to show; null means not now, and it waits again.
  IdleHint(TickerProvider vsync, HintPlan? Function() plan)
    : _planOf = plan,
      _controller = AnimationController(
        vsync: vsync,
        animationBehavior: AnimationBehavior.preserve,
      ) {
    _controller
      ..addListener(notifyListeners)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _hide();
          _wait(OnixMotion.hintRearm);
        }
      });
  }

  final HintPlan? Function() _planOf;
  final AnimationController _controller;
  Timer? _timer;
  HintPlan? _plan;
  bool _wanted = false;

  /// Whether the hint moves in its reduced version.
  bool reduced = false;

  HintMotion get _motion => HintMotion(reduced: reduced);

  /// The move on show, or null.
  HintPlan? get plan => _plan;

  /// The hand now, or null when nothing shows.
  HintFrame? get frame => _plan == null
      ? null
      : _motion.frameAt(_motion.duration * _controller.value);

  /// A game starts and waits for its first move.
  void start() {
    _wanted = true;
    resume();
  }

  /// Another screen or sheet covers the game: nothing shows or counts.
  void pause() {
    _timer?.cancel();
    _hide();
  }

  /// The game is in view again: the count starts over if its first move is
  /// still to come.
  void resume() {
    if (_wanted) {
      _wait(OnixMotion.hintWait);
    }
  }

  /// The player touched the screen: the hint goes at once, and the count
  /// starts again.
  void touched() {
    if (!_wanted) {
      return;
    }
    final shown = _plan != null;
    _hide();
    _wait(shown ? OnixMotion.hintRearm : OnixMotion.hintWait);
  }

  /// The first move was made: the hint does not come back in this game.
  void stop() {
    _wanted = false;
    pause();
  }

  void _wait(Duration time) {
    _timer?.cancel();
    _timer = Timer(time, _show);
  }

  void _show() {
    _plan = _planOf();
    if (_plan == null) {
      _wait(OnixMotion.hintWait);
      return;
    }
    _controller.duration = _motion.duration;
    unawaited(_controller.forward(from: 0));
  }

  void _hide() {
    if (_plan != null) {
      _plan = null;
      _controller.stop();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }
}

/// Draws an [IdleHint] over the stage.
class HintLayer extends StatelessWidget {
  /// The layer of [hint], whose piece [renderer] draws at the board's scale
  /// in the colors of [palette].
  const HintLayer(
    this.hint, {
    required this.renderer,
    required this.palette,
    required this.symbols,
    super.key,
  });

  /// The hint.
  final IdleHint hint;

  /// The renderer of the board.
  final IBoardRenderer renderer;

  /// The active theme's board palette.
  final Map<String, Color> palette;

  /// Whether the tiles show the symbol of their color (FR-18).
  final bool symbols;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: hint,
    builder: (context, _) {
      final plan = hint.plan;
      final frame = hint.frame;
      return plan == null || frame == null
          ? const SizedBox.shrink()
          : IgnorePointer(
              child: CustomPaint(
                key: ScreenKeys.hint,
                size: Size.infinite,
                painter: _HintPainter(
                  plan,
                  frame,
                  renderer,
                  palette,
                  symbols: symbols,
                  reduced: hint.reduced,
                ),
              ),
            );
    },
  );
}

class _HintPainter extends CustomPainter {
  _HintPainter(
    this._plan,
    this._frame,
    this._renderer,
    this._palette, {
    required this._symbols,
    required this._reduced,
  });

  final HintPlan _plan;
  final HintFrame _frame;
  final IBoardRenderer _renderer;
  final Map<String, Color> _palette;
  final bool _symbols;
  final bool _reduced;

  /// The hand of the prototype; the tip of its finger is at [_tip].
  static const String _hand =
      'M8 26V6a4.5 4.5 0 0 1 9 0v13a4 4 0 0 1 8 .6V21a3.8 3.8 0 0 1 7.4 1V24'
      'a3.6 3.6 0 0 1 7 1.2V34c0 7.4-5.4 12.8-12.8 12.8h-1.7c-4.4 0-7.6-2'
      '-10.2-5.8L.9 33.6a3.3 3.3 0 0 1 5-4.3L8 31.6Z';
  static const Offset _tip = Offset(12.5, 1.5);

  @override
  void paint(Canvas canvas, Size size) {
    final plan = _plan;
    final frame = _frame;
    final hand = plan.at(frame.carried);
    if (_reduced) {
      _paintWay(canvas, plan, frame.opacity);
    }
    if (frame.target > 0) {
      _paintTarget(canvas, plan, frame.target);
    }
    if (frame.ghost > 0) {
      _paintGhost(canvas, plan, hand, frame.ghost);
    }
    if (frame.ripple >= 0) {
      canvas.drawCircle(
        hand,
        6 + 12 * frame.ripple,
        _line(1.2, .5 * (1 - frame.ripple)),
      );
    }
    _paintHand(
      canvas,
      hand,
      frame.scale,
      _reduced ? frame.opacity : .95 * frame.opacity,
    );
  }

  static Paint _line(double width, double opacity) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..color = OnixColors.ivory.withValues(alpha: opacity);

  /// The dashed way to the target, for a hand that does not move.
  void _paintWay(Canvas canvas, HintPlan plan, double opacity) {
    final way = Path()
      ..moveTo(plan.from.dx, plan.from.dy)
      ..quadraticBezierTo(plan.bend.dx, plan.bend.dy, plan.to.dx, plan.to.dy);
    for (final metric in way.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += 8) {
        canvas.drawPath(
          metric.extractPath(at, math.min(at + 3, metric.length)),
          _line(1.4, .6 * opacity),
        );
      }
    }
  }

  void _paintTarget(Canvas canvas, HintPlan plan, double opacity) {
    final piece = plan.piece;
    if (piece != null) {
      _renderer.paintPreview(
        canvas,
        plan.target,
        true,
        _palette,
        fill: piece.fill,
        opacity: opacity,
      );
      return;
    }
    // A chevron over the end of the swipe, pointing its way.
    final way = plan.to - plan.from;
    canvas
      ..save()
      ..translate(plan.from.dx, plan.from.dy)
      ..rotate(way.direction)
      ..drawPath(
        Path()
          ..moveTo(50, -26)
          ..lineTo(66, -18)
          ..lineTo(50, -10),
        _line(1.4, .7 * opacity),
      )
      ..restore();
  }

  void _paintGhost(Canvas canvas, HintPlan plan, Offset hand, double shown) {
    final piece = plan.piece;
    if (piece == null) {
      return;
    }
    canvas.saveLayer(
      null,
      Paint()..color = Color.fromRGBO(0, 0, 0, .5 * shown),
    );
    _renderer
        .sized(_renderer.cellSize * _renderer.liftScale)
        .paintPiece(
          canvas,
          piece,
          hand - plan.grip - Offset(0, _renderer.liftRise),
          _palette,
          symbols: _symbols,
        );
    canvas.restore();
  }

  static void _paintHand(Canvas canvas, Offset at, double scale, double shown) {
    final path = OnixIcons.pathOf(_hand);
    canvas
      ..saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, shown))
      ..translate(at.dx, at.dy)
      ..scale(.92 * scale)
      ..translate(-_tip.dx, -_tip.dy)
      ..drawPath(
        path.shift(const Offset(0, 4)),
        Paint()
          ..color = const Color(0x80000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      )
      ..drawPath(path, Paint()..color = const Color(0xB815161A))
      ..drawPath(path, _line(1.5, 1))
      ..restore();
  }

  @override
  bool shouldRepaint(_HintPainter oldDelegate) =>
      oldDelegate._plan != _plan ||
      oldDelegate._frame != _frame ||
      oldDelegate._renderer.cellSize != _renderer.cellSize ||
      oldDelegate._symbols != _symbols;
}
