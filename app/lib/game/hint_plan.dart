import 'dart:math' as math;
import 'dart:ui';

import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

import '../theme/onix_motion.dart';
import 'line_clear.dart';
import 'stage_layout.dart';

/// The valid move the idle hint shows (FR-70): the finger goes [from] one
/// point [to] another, bending toward [bend]. It carries a [piece], held
/// [grip] away from its middle, to the cells [target]; or, without one, it
/// swipes.
class HintPlan {
  const HintPlan._({
    required this.from,
    required this.to,
    required this.bend,
    this.piece,
    this.grip = Offset.zero,
    this.target = const [],
  });

  /// Where the finger starts.
  final Offset from;

  /// Where it ends.
  final Offset to;

  /// The control point of the curve between them.
  final Offset bend;

  /// The piece it carries; null for a swipe.
  final PieceView? piece;

  /// How far from the middle of the piece the finger holds it.
  final Offset grip;

  /// The cells where the piece lands.
  final List<List<int>> target;

  /// Where the finger is [carried] of the way (0 to 1).
  Offset at(double carried) {
    final left = 1 - carried;
    return from * (left * left) +
        bend * (2 * left * carried) +
        to * (carried * carried);
  }

  /// The first piece of the tray of [view] that [fits] somewhere, to the
  /// place that fills the most rows when the game [framesRows], and to its
  /// first place otherwise; a stack goes to the middle cell if it is empty
  /// (spec §13). Null when none fits.
  static HintPlan? ofPiece(
    StageLayout layout,
    SessionView view,
    ITopology topology, {
    required bool Function(int slot, List<int> cell) fits,
    required bool framesRows,
  }) {
    final board = layout.board;
    final cells = [for (final cell in view.board.cells) cell.position];
    if (board.stacks) {
      final middle = board.boundsOf(cells).center;
      double far(List<int> cell) => (board.centreOf(cell) - middle).distance;
      final centre = cells.reduce((a, b) => far(b) < far(a) ? b : a);
      cells
        ..remove(centre)
        ..insert(0, centre);
    }
    for (final piece in view.tray) {
      if (piece.isPlaced || piece.slot >= layout.slots.length) {
        continue;
      }
      List<List<int>>? best;
      var bestRows = -1;
      for (final cell in cells) {
        if (!fits(piece.slot, cell)) {
          continue;
        }
        final covered = dropFootprint(topology, piece.cells, cell);
        final rows = framesRows
            ? LineClear.rowsFilledBy(covered, view.board, topology).length
            : 0;
        if (rows > bestRows) {
          best = covered;
          bestRows = rows;
        }
      }
      if (best != null) {
        return _carrying(
          piece,
          best,
          layout,
          turns: view.trayUse == TrayUse.pickAndRotate,
        );
      }
    }
    return null;
  }

  static HintPlan _carrying(
    PieceView piece,
    List<List<int>> target,
    StageLayout layout, {
    required bool turns,
  }) {
    final board = layout.board;
    final slot = layout.slots[piece.slot].centre;
    final lands = board.boundsOf(target).center;
    // The finger lets go below the piece, which is held above it, and the
    // piece shows its target under itself (spec §7.1).
    final finger = lands.translate(
      0,
      board.liftRise - board.cellSize * OnixMotion.liftElev,
    );
    final grip = board.stacks ? const Offset(10, -6) : Offset(8, turns ? 6 : 4);
    return HintPlan._(
      from: slot + grip,
      to: finger + grip,
      bend: board.stacks
          ? (slot + lands) / 2 + const Offset(60, 20)
          : (slot + finger) / 2 + const Offset(70, 0),
      piece: piece,
      grip: grip,
      target: target,
    );
  }

  /// A swipe under the board: to the right, or the next way around that
  /// [moves] a tile. Null when none does.
  static HintPlan? ofSwipe(
    StageLayout layout,
    SessionView view, {
    required bool Function(int direction) moves,
  }) {
    final board = layout.board;
    final middle = board
        .boundsOf([for (final cell in view.board.cells) cell.position])
        .center
        .translate(0, board.cellSize * 4.4);
    const turns = 12;
    for (var i = 0; i < turns; i++) {
      final way = Offset.fromDirection(2 * math.pi * i / turns);
      if (moves(board.directionOf(way * _swipe))) {
        return HintPlan._(
          from: middle - way * (_swipe / 2),
          to: middle + way * (_swipe / 2),
          bend: middle.translate(0, -6),
        );
      }
    }
    return null;
  }

  /// How long the swipe is.
  static const double _swipe = 70;
}
