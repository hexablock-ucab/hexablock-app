import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals, mapEquals;
import 'package:hexablock_application/hexablock_application.dart';
import 'package:material_ui/material_ui.dart';

import '../rendering/board_palette.dart';
import '../theme/onix_motion.dart';
import 'fit_motion.dart';
import 'merge_slide.dart';
import 'stack_cascade.dart';
import 'stage_layout.dart';
import 'tray_entry.dart';

/// How a tray piece shows in its slot now: whether it is [drawn] there or
/// only [outlined], how far it has come in ([entry]) and the extra [turn] in
/// radians while it rotates.
typedef TrayPieceLook = ({
  PieceView piece,
  bool drawn,
  bool outlined,
  EntryLook entry,
  double turn,
});

/// A piece on its way between the board and the tray, centred on [at], at
/// [scale] of the board's size.
typedef PieceFlight = ({PieceView piece, Offset at, double scale});

/// Where a held piece would land: its [cells] on the board, whether it
/// [fits], its [fill], the [blocked] cells and the [rows] it would fill, all
/// [opacity] faded in.
typedef DropPreview = ({
  List<List<int>> cells,
  bool fits,
  String fill,
  List<List<int>> blocked,
  List<List<List<int>>> rows,
  double opacity,
});

/// The layer of the stage that never moves (spec §6.4): the plate of the
/// board, the tray box and its slots.
class StageGround extends CustomPainter {
  /// The ground of [board] laid out by [layout].
  const StageGround(this.layout, this.board, this.palette, this.use);

  /// Where everything goes.
  final StageLayout layout;

  /// The board; only its cells matter.
  final BoardView board;

  /// The colors of the theme.
  final Map<String, Color> palette;

  /// How the player uses the tray.
  final TrayUse use;

  @override
  void paint(Canvas canvas, Size size) {
    layout.board.paintPlate(canvas, board, palette);
    final box = layout.trayBox;
    if (box == null) {
      return;
    }
    final tray = BoardPalette.trayOf(palette)
      ..paintBox(canvas, box, layout.trayRadius);
    final piece = layout.board.sized(layout.trayCell);
    for (final slot in layout.slots) {
      if (use == TrayUse.pickAndRotate) {
        tray.paintPieceSlot(canvas, slot.box);
      } else {
        piece.paintTrayWell(canvas, slot.centre, palette);
      }
    }
  }

  @override
  bool shouldRepaint(StageGround oldDelegate) =>
      oldDelegate.layout.board.cellSize != layout.board.cellSize ||
      oldDelegate.layout.trayBox != layout.trayBox ||
      oldDelegate.layout.slots.length != layout.slots.length ||
      oldDelegate.board.cells.length != board.cells.length ||
      !mapEquals(oldDelegate.palette, palette);
}

/// The layer of the stage that moves (spec §6.4): the tiles, the marks of a
/// drag, the tray pieces and everything in flight. It draws the frames the
/// screen computes and decides nothing.
class StagePainter extends CustomPainter {
  /// A frame of the stage laid out by [layout].
  const StagePainter({
    required this.layout,
    required this.board,
    required this.palette,
    required this.symbols,
    this.tray = const [],
    this.flights = const [],
    this.preview,
    this.cascade,
    this.merge,
    this.sheen,
    this.wave,
    this.waveAt = Duration.zero,
    this.shake = Offset.zero,
    this.boardOpacity = 1,
    this.spentAt,
    this.traySpent = 0,
  });

  /// Where everything goes.
  final StageLayout layout;

  /// The board, without what is drawn apart from it.
  final BoardView board;

  /// The colors of the theme.
  final Map<String, Color> palette;

  /// Whether the tiles carry the symbol of their color (FR-18).
  final bool symbols;

  /// The tray pieces.
  final List<TrayPieceLook> tray;

  /// The pieces going back to where they were (an undo or a redo).
  final List<PieceFlight> flights;

  /// Where the held piece would land, or null.
  final DropPreview? preview;

  /// The frame of a Sort cascade or a Lines placement, or null.
  final StackFrame? cascade;

  /// The frame of a Merge swipe, or null.
  final MergeFrame? merge;

  /// The sheen over a placed piece, or null.
  final ({List<List<int>> cells, String fill, double progress})? sheen;

  /// The wave of a completed figure, or null.
  final FitWave? wave;

  /// How long [wave] has been playing.
  final Duration waveAt;

  /// How far the stage shakes.
  final Offset shake;

  /// How visible the tiles are while an undo fades them.
  final double boardOpacity;

  /// How a lost game has darkened what is on each cell (spec §7.6).
  final double Function(List<int> position)? spentAt;

  /// How much it has darkened the pieces left in the tray.
  final double traySpent;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..translate(shake.dx, shake.dy);
    final renderer = layout.board;
    final preview = this.preview;
    // A stack hides the mark of the cell behind it.
    if (renderer.stacks && preview != null) {
      _paintPreview(canvas, preview);
    }
    final fading = boardOpacity < 1;
    if (fading) {
      canvas.saveLayer(
        null,
        Paint()..color = Color.fromRGBO(0, 0, 0, boardOpacity.clamp(0, 1)),
      );
    }
    final merge = this.merge;
    for (final ring in merge?.rings ?? const <MergeRing>[]) {
      renderer.paintRing(canvas, ring.at, ring.progress);
    }
    final cascade = this.cascade;
    renderer.paintCells(
      canvas,
      board,
      palette,
      symbols,
      over: (position) {
        if (cascade != null) {
          _paintCascade(canvas, cascade, position);
        }
        _paintSpent(canvas, position);
      },
    );
    if (merge != null) {
      _paintMerge(canvas, merge);
    }
    if (fading) {
      canvas.restore();
    }
    final wave = this.wave;
    if (wave != null) {
      _paintWave(canvas, wave);
    }
    final sheen = this.sheen;
    if (sheen != null) {
      renderer.paintSheen(
        canvas,
        sheen.cells,
        palette[sheen.fill] ?? const Color(0xFF888888),
        sheen.progress,
      );
    }
    if (!renderer.stacks && preview != null) {
      _paintPreview(canvas, preview);
    }
    _paintTray(canvas);
    for (final flight in flights) {
      renderer
          .sized(renderer.cellSize * flight.scale)
          .paintPiece(
            canvas,
            flight.piece,
            flight.at,
            palette,
            symbols: symbols,
          );
    }
    canvas.restore();
  }

  void _paintSpent(Canvas canvas, List<int> position) {
    final amount = spentAt?.call(position) ?? 0;
    if (amount <= 0) {
      return;
    }
    for (final cell in board.cells) {
      if (listEquals(cell.position, position)) {
        layout.board.paintSpentCell(canvas, cell, amount);
        return;
      }
    }
  }

  void _paintPreview(Canvas canvas, DropPreview preview) {
    if (preview.cells.isEmpty) {
      return;
    }
    layout.board.paintPreview(
      canvas,
      preview.cells,
      preview.fits,
      palette,
      fill: preview.fill,
      blocked: preview.blocked,
      opacity: preview.opacity,
    );
    for (final row in preview.rows) {
      layout.board.paintRowFrame(canvas, row.first, row.last, preview.opacity);
    }
  }

  void _paintTray(Canvas canvas) {
    for (final look in tray) {
      if (look.piece.slot >= layout.slots.length) {
        continue;
      }
      final at = layout.slots[look.piece.slot].centre;
      if (look.outlined) {
        layout.board
            .sized(layout.trayCell)
            .paintSlotOutline(canvas, look.piece, at);
      }
      if (!look.drawn || look.entry.scale <= 0) {
        continue;
      }
      final (:scale, :opacity) = look.entry;
      final layered = opacity < 1;
      if (layered) {
        canvas.saveLayer(
          null,
          Paint()..color = Color.fromRGBO(0, 0, 0, opacity),
        );
      }
      canvas
        ..save()
        ..translate(at.dx, at.dy)
        ..rotate(look.turn)
        ..scale(scale);
      layout.board
          .sized(layout.trayCell)
          .paintPiece(
            canvas,
            look.piece,
            Offset.zero,
            palette,
            symbols: symbols,
          );
      layout.board
          .sized(layout.trayCell)
          .paintSpentPiece(canvas, look.piece, Offset.zero, traySpent);
      canvas.restore();
      if (layered) {
        canvas.restore();
      }
    }
  }

  /// What moves over the cell at [position], so the stacks in front of it
  /// hide it: its loose tiles, lower ones first, then the flying ones on
  /// their arcs (spec §7.2). A tile flies over the stack it leaves and, from
  /// the peak of its arc, above both, over the one it lands on.
  void _paintCascade(Canvas canvas, StackFrame frame, List<int> position) {
    final renderer = layout.board;
    final loose = [
      for (final tile in frame.loose)
        if (listEquals(tile.at, position)) tile,
    ]..sort((a, b) => a.level - b.level);
    for (final tile in loose) {
      renderer.paintLooseTile(
        canvas,
        tile.fill,
        palette,
        renderer.stackTileCentre(tile.at, tile.level),
        light: tile.light,
        scale: tile.scale,
        opacity: tile.opacity,
        symbols: symbols,
      );
    }
    // The arc peaks 0.75 cell widths above the taller of the two stacks.
    final lift = renderer.cellSize * math.sqrt(3) * OnixMotion.sortArc;
    for (final tile in frame.flights) {
      if (!listEquals(tile.progress < .5 ? tile.from : tile.to, position)) {
        continue;
      }
      final from = renderer.stackTileCentre(tile.from, tile.fromLevel);
      final to = renderer.stackTileCentre(tile.to, tile.toLevel);
      final peak =
          math.min(
            renderer.stackTileCentre(tile.from, tile.peakFrom).dy,
            renderer.stackTileCentre(tile.to, tile.peakTo).dy,
          ) -
          lift;
      final h = (from.dy + to.dy) / 2 - peak;
      final e = tile.progress;
      final at = Offset(
        from.dx + (to.dx - from.dx) * e,
        from.dy + (to.dy - from.dy) * e - 4 * h * e * (1 - e),
      );
      final base = renderer.centreOf(tile.from);
      final end = renderer.centreOf(tile.to);
      renderer.paintLooseTile(
        canvas,
        tile.fill,
        palette,
        at,
        flip: math.cos(math.pi * e).abs(),
        angle: math.atan2(end.dy - base.dy, end.dx - base.dx),
      );
    }
  }

  /// The completed Fit figure, raised and lit column by column (§7.4).
  void _paintWave(Canvas canvas, FitWave wave) {
    for (final cell in board.cells) {
      if (cell.fills.isEmpty) {
        continue;
      }
      final w = wave.cellAt(cell.position, waveAt);
      if (w.lift == 0 && w.light == 0) {
        continue;
      }
      layout.board.paintLooseTile(
        canvas,
        cell.fills.last,
        palette,
        layout.board.centreOf(cell.position) - Offset(0, w.lift),
        light: .35 * w.light,
        symbols: symbols,
      );
    }
  }

  /// The sliding, pulsing and new tiles of a Merge swipe, back ones first
  /// (spec §7.5): stretched 1 + .06 s along the swipe and 1 − .05 s across.
  void _paintMerge(Canvas canvas, MergeFrame frame) {
    final renderer = layout.board;
    final placed = [
      for (final tile in frame.tiles)
        (
          tile: tile,
          at: Offset.lerp(
            renderer.centreOf(tile.from),
            renderer.centreOf(tile.to),
            tile.progress,
          )!,
        ),
    ]..sort((a, b) => a.at.dy.compareTo(b.at.dy));
    for (final (:tile, :at) in placed) {
      final from = renderer.centreOf(tile.from);
      final to = renderer.centreOf(tile.to);
      renderer.paintLooseTile(
        canvas,
        tile.label,
        palette,
        at,
        light: tile.light,
        scale: tile.scale,
        opacity: tile.opacity,
        flip: 1 + .06 * tile.stretch,
        across: 1 - .05 * tile.stretch,
        angle: math.atan2(to.dy - from.dy, to.dx - from.dx),
        oldLabel: tile.oldLabel,
        labelScale: tile.labelScale,
        labelOpacity: tile.labelOpacity,
      );
    }
  }

  @override
  bool shouldRepaint(StagePainter oldDelegate) => true;
}
