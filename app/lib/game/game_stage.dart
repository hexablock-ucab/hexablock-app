import 'dart:math' as math;

import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_type.dart';
import 'stage_layout.dart';
import 'stage_painter.dart';

/// Reads a touch on the tray slot numbered [slot].
typedef SlotTouch = void Function(int slot, PointerDownEvent event);

/// The stage of a game (spec §6.4): the ground that never moves, the layer
/// that does, and over them the areas that take touches. A touch is told as
/// it happens, so a piece lifts when the finger lands and a swipe slides
/// before it leaves.
class GameStage extends StatelessWidget {
  /// The stage whose moving layer [painter] draws again on every [motion].
  const GameStage({
    required this.layout,
    required this.painter,
    required this.motion,
    required this.palette,
    required this.inSlot,
    required this.board,
    required this.tray,
    required this.use,
    required this.onBoardDown,
    required this.onSlotDown,
    required this.onMove,
    required this.onUp,
    required this.onCancel,
    required this.onPick,
    required this.onTurn,
    this.picked,
    this.hint = '',
    super.key,
  });

  /// Where everything goes.
  final StageLayout layout;

  /// The moving layer as it is now.
  final StagePainter Function() painter;

  /// Tells when something on the moving layer moved: only that layer is
  /// built and painted again.
  final Listenable motion;

  /// The colors of the theme.
  final Map<String, Color> palette;

  /// The slots whose piece is there, not held, placed or on its way.
  final Set<int> inSlot;

  /// The board of the view.
  final BoardView board;

  /// The tray pieces of the view.
  final List<PieceView> tray;

  /// How the player uses the tray.
  final TrayUse use;

  /// The slot the player picked with a tap, or null.
  final int? picked;

  /// What to do, beside a given piece or under a board without a tray.
  final String hint;

  /// A finger landed on the board.
  final void Function(PointerDownEvent event) onBoardDown;

  /// A finger landed on a tray slot.
  final SlotTouch onSlotDown;

  /// The finger moved.
  final void Function(PointerMoveEvent event) onMove;

  /// The finger lifted.
  final void Function(PointerUpEvent event) onUp;

  /// The system took the touch.
  final void Function(PointerCancelEvent event) onCancel;

  /// A screen reader picked the piece in a slot.
  final void Function(int slot) onPick;

  /// An arrow of a slot was tapped.
  final void Function(int slot, {required bool clockwise}) onTurn;

  Widget _touchable(Key key, void Function(PointerDownEvent event) onDown) =>
      Listener(
        key: key,
        behavior: HitTestBehavior.opaque,
        onPointerDown: onDown,
        onPointerMove: onMove,
        onPointerUp: onUp,
        onPointerCancel: onCancel,
      );

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final picked = this.picked;
    final places = [
      for (final piece in tray)
        if (piece.slot < layout.slots.length)
          (piece: piece, place: layout.slots[piece.slot]),
    ];
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: CustomPaint(painter: StageGround(layout, board, palette, use)),
        ),
        RepaintBoundary(
          child: ListenableBuilder(
            listenable: motion,
            builder: (context, _) => CustomPaint(
              key: ScreenKeys.movingLayer,
              painter: painter(),
              size: Size.infinite,
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          bottom: 0,
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(
              height: layout.trayBox?.top,
              child: _touchable(ScreenKeys.board, onBoardDown),
            ),
          ),
        ),
        if (use == TrayUse.pick || use == TrayUse.pickAndRotate)
          for (final (:piece, :place) in places) ...[
            Positioned.fromRect(
              rect: place.box,
              child: Semantics(
                button: true,
                label: strings.text('trayPiece', {'n': piece.slot + 1}),
                selected: picked == piece.slot,
                onTap: piece.isPlaced ? null : () => onPick(piece.slot),
                child: _touchable(
                  ScreenKeys.traySlot(piece.slot),
                  (event) => onSlotDown(piece.slot, event),
                ),
              ),
            ),
            if (picked == piece.slot && !piece.isPlaced)
              Positioned.fromRect(
                rect: place.box.intersect(layout.trayBox!).deflate(3),
                child: const _PickedMark(),
              ),
            if (use == TrayUse.pickAndRotate) ...[
              _arrow(strings, piece, place.box.centerLeft, clockwise: false),
              _arrow(strings, piece, place.box.centerRight, clockwise: true),
            ],
          ],
        if (hint.isNotEmpty && use != TrayUse.pick) _hintText(context),
      ],
    );
  }

  // The arrow drawn 24 from its side of the slot, in the middle of its 48.
  Widget _arrow(
    AppStrings strings,
    PieceView piece,
    Offset side, {
    required bool clockwise,
  }) => Positioned(
    left: clockwise ? side.dx - TurnArrow.size : side.dx,
    top: side.dy - TurnArrow.size / 2,
    child: TurnArrow(
      key: clockwise
          ? ScreenKeys.trayRotateRight(piece.slot)
          : ScreenKeys.trayRotateLeft(piece.slot),
      clockwise: clockwise,
      label: strings.text(clockwise ? 'actionRotateRight' : 'actionRotateLeft'),
      // A held or flying piece turns nowhere: its arrows go with it.
      onPressed: piece.canRotate && inSlot.contains(piece.slot)
          ? () => onTurn(piece.slot, clockwise: clockwise)
          : null,
    ),
  );

  Widget _hintText(BuildContext context) {
    final box = layout.trayBox;
    final text = Text(
      hint,
      textAlign: box == null ? TextAlign.center : TextAlign.start,
      style: OnixType.label.copyWith(
        color: DesignColors.of(context).color('text-muted'),
      ),
    );
    return box == null
        ? Positioned(left: 16, right: 16, bottom: 16, child: text)
        : Positioned(
            left: box.left + 112,
            right: 24,
            top: box.top,
            height: box.height,
            child: Align(alignment: Alignment.centerLeft, child: text),
          );
  }
}

/// The frame of the slot whose piece a tap picked: the way to place a piece
/// without dragging it.
class _PickedMark extends StatelessWidget {
  const _PickedMark();

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: DesignColors.of(context).color('drop-valid'),
          width: 1.4,
        ),
      ),
    ),
  );
}

/// The arrow that turns a tray piece 60° (spec §7.4): an arc of radius 7
/// with its head, in the middle of 48 × 48 that take the touch; nothing
/// shows while the piece cannot turn.
class TurnArrow extends StatelessWidget {
  /// An arrow that runs [onPressed]; null hides it.
  const TurnArrow({
    required this.clockwise,
    required this.label,
    required this.onPressed,
    super.key,
  });

  /// The side of the area that takes the touch (NFR-07b).
  static const double size = 48;

  /// Which way it turns.
  final bool clockwise;

  /// What screen readers say.
  final String label;

  /// What a tap does; null hides the arrow.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: onPressed == null
        ? null
        : Semantics(
            button: true,
            label: label,
            excludeSemantics: true,
            onTap: onPressed,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              // On touch, like the prototype: the piece turns at once.
              onTapDown: (_) => onPressed!(),
              child: CustomPaint(
                painter: _TurnArrowPainter(
                  DesignColors.of(context).color('icon-soft'),
                  clockwise: clockwise,
                ),
              ),
            ),
          ),
  );
}

class _TurnArrowPainter extends CustomPainter {
  const _TurnArrowPainter(this.color, {required this.clockwise});

  final Color color;
  final bool clockwise;

  static const double _radius = 7;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(clockwise ? 1 : -1, 1);
    const start = -52 * math.pi / 180;
    const end = 232 * math.pi / 180;
    final out = Offset.fromDirection(end);
    final along = Offset(-out.dy, out.dx);
    final tip = out * _radius;
    const h = _radius * .78;
    canvas.drawArc(
      Rect.fromCircle(center: Offset.zero, radius: _radius),
      start,
      end - start,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 1.7
        ..color = color,
    );
    final head = Path()
      ..addPolygon([
        tip + along * (h * .8),
        tip + out * (h * .5) - along * (h * .12),
        tip - out * (h * .5) - along * (h * .12),
      ], true);
    canvas
      ..drawPath(head, Paint()..color = color)
      ..drawPath(
        head,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = .85
          ..color = color,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_TurnArrowPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.clockwise != clockwise;
}
