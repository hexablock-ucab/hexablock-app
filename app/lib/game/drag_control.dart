import 'dart:math' as math;

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/onix_motion.dart';
import 'stage_layout.dart';

/// The piece a finger holds: where it came from and where it would land.
class ActiveDrag {
  /// The drag of [piece], from the tray or from the board.
  ActiveDrag({
    required this.piece,
    required this.fromBoard,
    required this.origin,
    required this.held,
    this.originScale = 1,
    this.originCell = const [],
    this.ownBoardCells = const {},
  });

  final PieceView piece;
  final bool fromBoard;

  /// The centre of the piece when the finger took it, on the stage.
  final Offset origin;
  final double originScale;

  /// The cell the finger took a placed piece by.
  final List<int> originCell;
  final Set<String> ownBoardCells;

  /// Where the held piece's centre goes once fully lifted: the finger,
  /// raised by the renderer's lift rise.
  Offset held;
  List<int>? snappedTarget;
  List<List<int>> previewCells = const [];
  List<List<int>> blockedCells = const [];
  List<List<List<int>>> filledRows = const [];
  bool fits = false;
  bool isOutsideBoard = true;
  bool isSameOrigin = false;
}

/// A released piece on its way to its target or back to where it was.
class ReturningPiece {
  /// The flight of [piece] between two places of the stage.
  const ReturningPiece({
    required this.piece,
    required this.from,
    required this.to,
    required this.hiddenBoardCells,
    this.fromScale = 1,
    this.toScale = 1,
    this.placing = false,
    this.squashes = false,
  });

  final PieceView piece;
  final Offset from;
  final Offset to;
  final Set<String> hiddenBoardCells;
  final double fromScale;
  final double toScale;

  /// Whether the piece is settling on its target rather than going back.
  final bool placing;

  /// Whether it lands like a stack: on its target at 60 % of the way,
  /// squashed to .96, then back to its size (spec §8, `arrastre.soltar`).
  final bool squashes;

  static const double _touches = .6;

  /// Where its centre is [e] of the way, already eased.
  Offset centreAt(double e) =>
      Offset.lerp(from, to, squashes ? math.min(1, e / _touches) : e)!;

  /// Its scale [e] of the way, already eased.
  double scaleAt(double e) {
    if (!squashes) {
      return fromScale + (toScale - fromScale) * e;
    }
    return e < _touches
        ? fromScale + (.96 - fromScale) * e / _touches
        : .96 +
              .04 *
                  OnixMotion.easeOutBack.transform(
                    ((e - _touches) / (1 - _touches)).clamp(0, 1),
                  );
  }
}

/// The rules of dragging a piece (spec §7.1): where it would land, how far
/// it snaps and how it looks while held. The screen only follows the finger.
class DragControl {
  /// The control over [topology], asking [fitsAt] and [rowsFilledBy] what the
  /// game accepts.
  DragControl(
    ITopology topology,
    bool Function(int slot, List<int> target) fitsAt,
    List<List<List<int>>> Function(List<List<int>> cells) rowsFilledBy,
  ) : _topology = topology,
      _fitsAt = fitsAt,
      _rowsFilledBy = rowsFilledBy;

  final ITopology _topology;
  final bool Function(int slot, List<int> target) _fitsAt;
  final List<List<List<int>>> Function(List<List<int>> cells) _rowsFilledBy;

  /// Short magnet radius (in board hex radii) to snap to the nearest valid
  /// neighboring cell when slightly off-center.
  static const double _magnetRadiusFactor = 1.45;

  /// The same for a stack, which has one cell (spec §7.2).
  static const double _stackMagnetFactor = 1.05;

  /// The text that names [cell] in a set.
  static String cellKey(List<int> cell) => '${cell[0]},${cell[1]}';

  /// The scale of a tray piece against the board's.
  static double trayScale(StageLayout layout) =>
      layout.trayCell / layout.board.cellSize;

  /// The cells of [board] a placed [piece] covers.
  static List<List<int>> cellsOf(PieceView piece, BoardView board) => [
    for (final cell in board.cells)
      if (cell.fills.isNotEmpty && cell.fills.last == piece.fill) cell.position,
  ];

  /// Reads where [drag] would land with the finger at [finger] on the stage,
  /// and marks its cells and the rows it would fill.
  void measure(
    ActiveDrag drag,
    Offset finger,
    SessionView view,
    StageLayout layout,
  ) {
    final renderer = layout.board;
    // The piece is held liftRise above the finger, and its target is read
    // 0.9 R below its centre, so the silhouette shows under the held piece
    // (specification §7.1).
    drag
      ..held = finger.translate(0, -renderer.liftRise)
      ..snappedTarget = null
      ..previewCells = const []
      ..blockedCells = const []
      ..filledRows = const []
      ..fits = false
      ..isOutsideBoard = true
      ..isSameOrigin = false;
    final middleCell = dropMiddleCell(_topology, drag.piece.cells);
    final drawnMiddle =
        drag.held.translate(0, renderer.cellSize * OnixMotion.liftElev) +
        renderer.pieceCellOffset(drag.piece, middleCell);
    final rawTarget = renderer.cellAt(drawnMiddle, view.board);

    final onBoard = {for (final c in view.board.cells) cellKey(c.position): c};

    List<List<int>> boardCellsFor(List<int> target) => [
      for (final pos in dropFootprint(_topology, drag.piece.cells, target))
        if (onBoard.containsKey(cellKey(pos))) pos,
    ];

    bool sameAsOrigin(List<int> target) {
      if (!drag.fromBoard || drag.ownBoardCells.isEmpty) {
        return false;
      }
      final fp = dropFootprint(_topology, drag.piece.cells, target);
      return fp.length == drag.ownBoardCells.length &&
          fp.every((pos) => drag.ownBoardCells.contains(cellKey(pos)));
    }

    bool targetFits(List<int> target) =>
        _fitsAt(drag.piece.slot, target) || sameAsOrigin(target);

    // The cell under the piece or, within a short magnet, the closest of its
    // neighbors where it fits.
    var target = targetFits(rawTarget) ? rawTarget : null;
    if (target == null) {
      var best =
          renderer.cellSize *
          (renderer.stacks ? _stackMagnetFactor : _magnetRadiusFactor);
      for (final neighbor in _topology.neighborsOf(Coordinate(rawTarget))) {
        final candidate = [
          for (var i = 0; i < neighbor.dimension; i++) neighbor.component(i),
        ];
        final distance = (renderer.centreOf(candidate) - drawnMiddle).distance;
        if (distance <= best && targetFits(candidate)) {
          best = distance;
          target = candidate;
        }
      }
    }
    if (target != null) {
      final cells = boardCellsFor(target);
      drag
        ..snappedTarget = target
        ..previewCells = cells
        ..filledRows = _rowsFilledBy(cells)
        ..fits = true
        ..isOutsideBoard = false
        ..isSameOrigin = sameAsOrigin(target);
      return;
    }

    // Over the tray, or a stack between cells: no mark (spec §7.1, §7.2).
    final tray = layout.trayBox;
    final overTray = tray != null && finger.dy >= tray.top;
    final covered = boardCellsFor(rawTarget);
    if (covered.isEmpty || overTray || renderer.stacks) {
      return;
    }
    drag
      ..snappedTarget = rawTarget
      ..previewCells = covered
      ..blockedCells = [
        for (final cell in covered)
          if (onBoard[cellKey(cell)]!.fills.isNotEmpty &&
              !drag.ownBoardCells.contains(cellKey(cell)))
            cell,
      ]
      ..isOutsideBoard = false;
  }

  /// Where the centre of the held piece is, [lift] of the way up.
  static Offset heldCentre(ActiveDrag drag, double lift) =>
      Offset.lerp(drag.origin, drag.held, lift)!;

  /// The scale of the held piece, [lift] of the way from its slot's to the
  /// board's.
  static double heldScale(ActiveDrag drag, double lift, double liftScale) {
    return drag.originScale + (liftScale - drag.originScale) * lift;
  }
}
