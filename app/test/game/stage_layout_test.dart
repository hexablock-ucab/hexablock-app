import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/game/stage_layout.dart';
import 'package:hexablock_app/rendering/hex_board_renderer.dart';
import 'package:hexablock_app/rendering/onix/tile_look.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

// The stage against the numbers the prototype `ronda-2.html` computes for
// the same boards and pieces at 390 × 844 and 360 × 640 (spec §6.4).
void main() {
  const wide = Size(390, 724);
  const small = Size(360, 520);

  test(
    'should_place_three_stacks_over_the_tray_when_the_cells_hold_stacks',
    () {
      final renderer = HexBoardRenderer(
        1,
        Offset.zero,
        look: const StackTileLook(),
      );

      final layouts = [
        for (final size in [wide, small])
          _layout(renderer, _regular(2), const [], 3, TrayUse.pick, size),
      ];

      expect(layouts[0].board.cellSize, closeTo(40.77, .03));
      expect(layouts[0].board.centreOf([0, 0]), _near(195, 312.43));
      expect(layouts[0].trayBox, const Rect.fromLTWH(10, 586, 370, 128));
      expect(layouts[0].slots.map((s) => s.centre), [
        _near(77, 670),
        _near(195, 670),
        _near(313, 670),
      ]);
      expect(layouts[1].board.cellSize, closeTo(37.36, .03));
      expect(layouts[1].board.centreOf([0, 0]), _near(180, 208.55));
      expect(layouts[1].slots.first.centre, _near(70.67, 466));
    },
  );

  test(
    'should_give_each_piece_a_third_of_the_tray_when_pieces_do_not_turn',
    () {
      final renderer = HexBoardRenderer(1, Offset.zero);

      final layouts = [
        for (final size in [wide, small])
          _layout(
            HexBoardRenderer(1, Offset.zero),
            _regular(4),
            [
              PieceView(0, const [
                [0, 0],
              ], 'red'),
            ],
            3,
            TrayUse.pick,
            size,
          ),
      ];

      expect(renderer.largestCell, 26);
      expect(layouts[0].board.cellSize, closeTo(22.79, .03));
      expect(layouts[0].board.centreOf([0, 0]), _near(195, 301));
      expect(layouts[0].trayCell, closeTo(14.63, .02));
      expect(layouts[0].slots.map((s) => s.centre), [
        _near(75.67, 660),
        _near(195, 660),
        _near(314.33, 660),
      ]);
      expect(layouts[1].board.cellSize, closeTo(20.88, .03));
      expect(layouts[1].trayCell, closeTo(13.18, .02));
    },
  );

  test('should_row_the_slots_under_the_figure_when_pieces_turn', () {
    final renderer = HexBoardRenderer(
      1,
      Offset.zero,
      look: const OutlineTileLook(.9),
    );

    final layouts = [
      for (final size in [wide, small])
        _layout(
          renderer,
          _prototypeFigure,
          [
            for (var i = 0; i < _prototypePieces.length; i++)
              PieceView(i, _prototypePieces[i], 'red'),
          ],
          5,
          TrayUse.pickAndRotate,
          size,
        ),
    ];

    expect(layouts[0].board.cellSize, closeTo(36.91, .03));
    expect(layouts[0].board.centreOf([0, 0]), _near(242.95, 273.05));
    expect(layouts[0].trayCell, closeTo(11.71, .02));
    expect(layouts[0].slots.map((s) => s.centre), [
      _near(103.5, 493.71),
      _near(286.5, 493.71),
      _near(103.5, 580.23),
      _near(286.5, 580.23),
      _near(195, 666.74),
    ]);
    expect(layouts[0].slots.first.box.size, _sized(175, 78.51));
    expect(layouts[1].board.cellSize, closeTo(33.82, .03));
    expect(layouts[1].trayCell, closeTo(9.24, .02));
    expect(layouts[1].slots.last.centre, _near(180, 469.98));
  });

  test('should_center_the_board_when_the_game_has_no_tray', () {
    final renderer = HexBoardRenderer(1, Offset.zero, look: NumberTileLook());

    final layout = _layout(
      renderer,
      _regular(2),
      const [],
      0,
      TrayUse.none,
      wide,
    );

    expect(layout.board.cellSize, closeTo(40.77, .03));
    expect(layout.board.centreOf([0, 0]), _near(195, 340.28));
    expect(layout.trayBox, isNull);
  });
}

StageLayout _layout(
  HexBoardRenderer renderer,
  List<List<int>> cells,
  List<PieceView> tray,
  int slots,
  TrayUse use,
  Size size,
) => StageLayout.of(
  renderer,
  BoardView([for (final cell in cells) CellView(cell, const [], '', const [])]),
  tray,
  slots,
  use,
  HexTopology(),
  size,
);

Matcher _near(double x, double y) => isA<Offset>()
    .having((o) => o.dx, 'dx', closeTo(x, .05))
    .having((o) => o.dy, 'dy', closeTo(y, .05));

Matcher _sized(double width, double height) => isA<Size>()
    .having((s) => s.width, 'width', closeTo(width, .05))
    .having((s) => s.height, 'height', closeTo(height, .05));

List<List<int>> _regular(int radius) => [
  for (var r = -radius; r <= radius; r++)
    for (
      var q = math.max(-radius, -r - radius);
      q <= math.min(radius, -r + radius);
      q++
    )
      [q, r],
];

const _prototypeFigure = [
  [-1, -3], [0, -3], [1, -3], [3, -3], [-2, -2], [-1, -2], [0, -2], //
  [1, -2], [2, -2], [0, -1], [1, -1], [2, -1], [-3, 0], [-2, 0], //
  [-1, 0], [0, 0], [1, 0], [-2, 1], [-1, 1],
];

const _prototypePieces = [
  [
    [0, 0],
    [1, 0],
    [1, 1],
  ],
  [
    [0, 0],
    [1, 0],
    [2, 0],
    [2, -1],
  ],
  [
    [0, 0],
    [1, -1],
    [-1, 2],
    [0, 1],
  ],
  [
    [0, 0],
    [0, -1],
    [0, -2],
  ],
  [
    [0, 0],
    [-1, 0],
    [1, -1],
    [0, -1],
    [-1, -1],
  ],
];
