import 'dart:math' as math;

import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:material_ui/material_ui.dart';

import '../rendering/board_renderer.dart';

/// One slot of the tray: the [box] that takes its touches and the [centre]
/// its piece is drawn at.
typedef TraySlotPlace = ({Rect box, Offset centre});

/// Where everything of a game goes on the stage, the space under the HUD
/// (spec §6.4): the board, the tray box, its slots and the size of their
/// pieces. Translated from the `layout` functions of the prototype
/// `ronda-2.html`; it asks how the tray is used and whether the cells hold
/// stacks, never which game it lays out (C-20).
class StageLayout {
  StageLayout._(
    this.board, {
    this.trayBox,
    this.trayRadius = 26,
    this.slots = const [],
    this.trayCell = 0,
    this.labelY = 0,
  });

  /// The layout of [board] and of a tray of [slotCount] slots used as [use]
  /// on a stage of [size]; [tray] and [topology] tell how much room the
  /// pieces that turn need, [unit] how large cells are.
  factory StageLayout.of(
    IBoardRenderer unit,
    BoardView board,
    List<PieceView> tray,
    int slotCount,
    TrayUse use,
    ITopology topology,
    Size size,
  ) {
    final cells = [for (final cell in board.cells) cell.position];
    if (cells.isEmpty || size.width <= 2 * margin || size.height <= 0) {
      return StageLayout._(unit.sized(1));
    }
    return switch (use) {
      TrayUse.pickAndRotate => _turning(unit, cells, tray, topology, size),
      TrayUse.pick when unit.stacks => _stacks(unit, cells, slotCount, size),
      TrayUse.pick => _pieces(unit, cells, tray, slotCount, size),
      TrayUse.given => _given(unit, cells, size),
      TrayUse.none => _alone(unit, cells, size),
    };
  }

  /// The space at the sides of the stage.
  static const double margin = 16;

  /// How much wider than the cells the plate of a board is, in cell sizes.
  static const double _plate = .12;

  /// The board, with its cells on the stage.
  final IBoardRenderer board;

  /// The box of the tray, or null without one.
  final Rect? trayBox;

  /// The radius of the corners of [trayBox].
  final double trayRadius;

  /// The slots by their number.
  final List<TraySlotPlace> slots;

  /// The size of a cell of a tray piece.
  final double trayCell;

  /// The height of the combo label on the stage.
  final double labelY;

  // Three loose stacks over a box of 128 (Hexa Sort).
  static StageLayout _stacks(
    IBoardRenderer unit,
    List<List<int>> cells,
    int slotCount,
    Size size,
  ) {
    const trayHeight = 128.0;
    final trayY = size.height - trayHeight - 10;
    final bounds = unit.sized(1).boundsOf(cells);
    // The stacks rise over their cells: a short stage leaves them room.
    const rise = 1.6;
    final cell = [
      unit.largestCell,
      (size.width - 2 * margin) / (bounds.width + _plate),
      (trayY - 6) / (bounds.height + rise),
    ].reduce(math.min);
    final centreY = (trayY - 6) / 2 + cell * .55;
    final gap = math.min(118.0, (size.width - 2 * margin) / slotCount);
    return StageLayout._(
      _centred(unit, bounds, cell, Offset(size.width / 2, centreY)),
      trayBox: _box(size, trayY, trayHeight),
      trayCell: cell * .8,
      labelY: centreY - 3.2 * cell,
      slots: [
        for (var i = 0; i < slotCount; i++)
          _slotAt(
            Offset(
              size.width / 2 + (i - (slotCount - 1) / 2) * gap,
              trayY + 84,
            ),
            Size(math.min(gap, 108), 108),
            const Offset(0, -22),
          ),
      ],
    );
  }

  // Flat pieces that never turn, over a box of 112 (Hexa Lines).
  static StageLayout _pieces(
    IBoardRenderer unit,
    List<List<int>> cells,
    List<PieceView> tray,
    int slotCount,
    Size size,
  ) {
    const trayHeight = 112.0;
    final trayY = size.height - trayHeight - 10;
    final bounds = unit.sized(1).boundsOf(cells);
    final cell = [
      unit.largestCell,
      (size.width - 2 * margin) / (bounds.width + _plate),
      (trayY - 8) / (bounds.height + _plate),
    ].reduce(math.min);
    final gap = (size.width - 2 * margin) / slotCount;
    final room = _roomFor(unit, tray);
    final centreY = (trayY - 8) / 2 + 4;
    return StageLayout._(
      _centred(unit, bounds, cell, Offset(size.width / 2, centreY)),
      trayBox: _box(size, trayY, trayHeight),
      trayCell: [
        15.0,
        (gap - 18) / room.width,
        (trayHeight - 22) / room.height,
      ].reduce(math.min),
      labelY: centreY,
      slots: [
        for (var i = 0; i < slotCount; i++)
          _slotAt(
            Offset(margin + gap * (i + .5), trayY + trayHeight / 2 + 2),
            Size(gap, trayHeight + 16),
            Offset.zero,
          ),
      ],
    );
  }

  // Slots with two arrows each, in rows (Hexa Fit): the more pieces, the
  // smaller the board and its tray pieces.
  static StageLayout _turning(
    IBoardRenderer unit,
    List<List<int>> cells,
    List<PieceView> tray,
    ITopology topology,
    Size size,
  ) {
    const gap = 8.0;
    const arrows = 96.0;
    final inner = size.width - 2 * margin;
    final count = math.max(1, tray.length);
    final columns = ((inner + gap) / (160 + gap) + .01).floor().clamp(1, count);
    final rows = (count / columns).ceil();
    final width = (inner - gap * (columns - 1)) / columns;
    final room = _roomForTurning(unit, tray, topology);
    final pieceWidth = width - arrows - 8;
    final bounds = unit.sized(1).boundsOf(cells);
    var trayCell = pieceWidth / room.width;
    var cell = unit.largestCell;
    var height = 0.0;
    var trayHeight = 0.0;
    var trayY = 0.0;
    for (var i = 0; i < 30; i++) {
      height = math.max(56, room.height * trayCell + 10);
      trayHeight = rows * height + (rows - 1) * gap;
      trayY = size.height - 18 - trayHeight;
      cell = [
        unit.largestCell,
        inner / (bounds.width + .1 * math.sqrt(3)),
        (trayY - 18) / (bounds.height + .18),
      ].reduce(math.min);
      final next = math.min(pieceWidth / room.width, .4 * cell);
      final settled = (next - trayCell).abs() < .01;
      trayCell = next;
      if (settled) {
        break;
      }
    }
    final centreY = (trayY - 8) / 2;
    return StageLayout._(
      _centred(unit, bounds, cell, Offset(size.width / 2, centreY)),
      trayBox: _box(size, trayY - 8, trayHeight + 16),
      trayRadius: 22,
      trayCell: trayCell,
      labelY: centreY,
      slots: [
        for (var i = 0; i < tray.length; i++)
          _turningSlot(
            i,
            columns: columns,
            count: count,
            gap: gap,
            inner: inner,
            size: Size(width, height),
            top: trayY,
          ),
      ],
    );
  }

  static TraySlotPlace _turningSlot(
    int i, {
    required int columns,
    required int count,
    required double gap,
    required double inner,
    required Size size,
    required double top,
  }) {
    final row = i ~/ columns;
    final inRow = math.min(columns, count - row * columns);
    final left =
        margin + (inner - (inRow * size.width + (inRow - 1) * gap)) / 2;
    final box =
        Offset(
          left + (i - row * columns) * (size.width + gap),
          top + row * (size.height + gap),
        ) &
        size;
    return (box: box, centre: box.center);
  }

  // A board alone on the stage (Hexa Merge).
  static StageLayout _alone(
    IBoardRenderer unit,
    List<List<int>> cells,
    Size size,
  ) {
    final bounds = unit.sized(1).boundsOf(cells);
    final centre = Offset(size.width / 2, size.height * .47);
    final cell = [
      unit.largestCell,
      (size.width - 2 * margin) / (bounds.width + _plate),
      2 * (size.height - centre.dy) / (bounds.height + _plate),
    ].reduce(math.min);
    return StageLayout._(
      _centred(unit, bounds, cell, centre),
      labelY: centre.dy - 4 * cell,
    );
  }

  // The piece given, beside the hint of what to do with it: the generic
  // tray of a variant that has no drawing of its own.
  static StageLayout _given(
    IBoardRenderer unit,
    List<List<int>> cells,
    Size size,
  ) {
    const trayHeight = 112.0;
    final trayY = size.height - trayHeight - 10;
    final bounds = unit.sized(1).boundsOf(cells);
    final cell = [
      unit.largestCell,
      (size.width - 2 * margin) / (bounds.width + _plate),
      (trayY - 8) / (bounds.height + _plate),
    ].reduce(math.min);
    final centreY = (trayY - 8) / 2 + 4;
    return StageLayout._(
      _centred(unit, bounds, cell, Offset(size.width / 2, centreY)),
      trayBox: _box(size, trayY, trayHeight),
      trayCell: 15,
      labelY: centreY,
      slots: [
        _slotAt(
          Offset(margin + 48, trayY + trayHeight / 2 + 2),
          const Size(96, trayHeight),
          Offset.zero,
        ),
      ],
    );
  }

  static Rect _box(Size size, double top, double height) =>
      Rect.fromLTWH(margin - 6, top, size.width - 2 * margin + 12, height);

  static TraySlotPlace _slotAt(Offset centre, Size size, Offset shift) => (
    box: Rect.fromCenter(
      center: centre + shift,
      width: size.width,
      height: size.height,
    ),
    centre: centre,
  );

  static IBoardRenderer _centred(
    IBoardRenderer unit,
    Rect bounds,
    double cell,
    Offset centre,
  ) => unit.sized(cell, centre - bounds.center * cell);

  // The pieces keep one size from tray to tray: there is always room for
  // four cells in a row, the longest piece of a catalog, or for more when a
  // piece is larger.
  static Size _roomFor(IBoardRenderer unit, List<PieceView> tray) {
    var width = 4 * math.sqrt(3);
    var height = 5.85;
    for (final piece in tray) {
      final bounds = unit.sized(1).boundsOf(piece.cells);
      width = math.max(width, bounds.width);
      height = math.max(height, bounds.height);
    }
    return Size(width, height);
  }

  // The room the largest piece needs whichever way it is turned.
  static Size _roomForTurning(
    IBoardRenderer unit,
    List<PieceView> tray,
    ITopology topology,
  ) {
    var width = 1.0;
    var height = 1.0;
    for (final piece in tray) {
      final cells = [for (final cell in piece.cells) Coordinate(cell)];
      for (var turn = 0; turn < 6; turn++) {
        final bounds = unit.sized(1).boundsOf([
          for (final cell in cells) _numbers(topology.rotate(cell, turn)),
        ]);
        width = math.max(width, bounds.width);
        height = math.max(height, bounds.height);
      }
    }
    return Size(width, height);
  }

  static List<int> _numbers(Coordinate at) => [
    for (var i = 0; i < at.dimension; i++) at.component(i),
  ];
}
