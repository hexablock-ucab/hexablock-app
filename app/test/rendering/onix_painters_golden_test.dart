import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/rendering/onix/board_plate_painter.dart';
import 'package:hexablock_app/rendering/onix/hex_geometry.dart';
import 'package:hexablock_app/rendering/onix/line_tile_painter.dart';
import 'package:hexablock_app/rendering/onix/merge_tile_painter.dart';
import 'package:hexablock_app/rendering/onix/onix_colors.dart';
import 'package:hexablock_app/rendering/onix/onix_paint.dart';
import 'package:hexablock_app/rendering/onix/sort_tile_painter.dart';
import 'package:hexablock_app/rendering/onix/tray_painter.dart';
import 'package:hexablock_app/theme/design_tokens.g.dart';
import 'package:hexablock_app/theme/hexablock_theme.dart';
import 'package:material_ui/material_ui.dart';

/// The specimen sheets compared with the prototype `ronda-2.html` drawing
/// the same tiles at the same places (`docs/ui/compare/onix-b/`). The
/// coordinates are the arguments of the prototype's `stack8`, `mtileSvg`,
/// `tile7`, `boardS`, `boardSort` and `trayBox`.
const List<String> _keys = [
  'red',
  'orange',
  'yellow',
  'green',
  'cyan',
  'violet',
];

/// The sheets are drawn at three times their size, like a 3x screen.
const double _zoom = 3;

final Map<String, int> _tokens = designColorsByTheme['dark']!;

Color _tile(String key) => Color(_tokens['tile-$key']!);

Color _token(String name) => Color(_tokens[name]!);

final PlateColors _plateColors = (
  plate: _token('plate'),
  sideLeft: _token('plate-side-left'),
  sideRight: _token('plate-side-right'),
  well: _token('cell-empty'),
);

final PlateColors _sortPlateColors = (
  plate: _token('plate'),
  sideLeft: _token('plate-side-left'),
  sideRight: _token('plate-side-right'),
  well: _token('well'),
);

SortTile _sortTile(String key) =>
    (color: _tile(key), symbol: OnixSymbol.ofKey(key)!);

List<Offset> _patch(Offset origin, double radius, double squash) => [
  for (final (q, r) in HexGeometry.ordered(const [
    (0, -1),
    (1, -1),
    (-1, 0),
    (0, 0),
    (1, 0),
    (-1, 1),
    (0, 1),
  ]))
    HexGeometry.axialToPixel(origin, radius, squash, q, r),
];

void _sort(Canvas canvas) {
  const painter = SortTilePainter(30 * .84);
  for (var i = 0; i < 6; i++) {
    final key = _keys[i];
    painter.paintStack(canvas, Offset(36 + i * 57.6, 80), [
      _sortTile(_keys[(i + 5) % 6]),
      _sortTile(key),
      _sortTile(key),
    ], '2');
  }
}

void _merge(Canvas canvas) {
  final painter = MergeTilePainter(22, OnixColors.fromTokens(_tokens));
  for (var i = 0; i < 14; i++) {
    final value = 2 << i;
    painter.paint(canvas, Offset(32 + (i % 7) * 49, i < 7 ? 45 : 105), value);
  }
}

void _lines(Canvas canvas) {
  const painter = LineTilePainter(26 * .88);
  for (var i = 0; i < 6; i++) {
    painter.paint(canvas, Offset(35 + i * 58, 40), _tile(_keys[i]));
    painter.paint(
      canvas,
      Offset(35 + i * 58, 95),
      _tile(_keys[i]),
      symbol: OnixSymbol.ofKey(_keys[i]),
    );
  }
}

void _plates(Canvas canvas) {
  const linesOrigin = Offset(95, 70);
  BoardPlatePainter(_plateColors)
      .paint(canvas, _patch(linesOrigin, 22, .9), 22, .9);
  const tile = LineTilePainter(22 * .88);
  tile.paint(
    canvas,
    HexGeometry.axialToPixel(linesOrigin, 22, .9, 0, 0),
    _tile('red'),
  );
  tile.paint(
    canvas,
    HexGeometry.axialToPixel(linesOrigin, 22, .9, 1, 0),
    _tile('cyan'),
  );
  const sortOrigin = Offset(265, 70);
  BoardPlatePainter(
    _sortPlateColors,
    stacks: true,
  ).paint(canvas, _patch(sortOrigin, 26, .8), 26, .8);
  const SortTilePainter(26 * .84).paintStack(
    canvas,
    HexGeometry.axialToPixel(sortOrigin, 26, .8, 0, 0),
    [_sortTile('yellow'), _sortTile('violet')],
    '1',
  );
}

void _trays(Canvas canvas) {
  final painter = TrayPainter(
    well: _token('well'),
    wellStrong: _token('well-strong'),
  );
  painter.paintBox(canvas, const Rect.fromLTWH(10, 10, 340, 128), 26);
  for (final dx in const [-1, 0, 1]) {
    painter.paintStackSlot(
      canvas,
      Offset(180 + dx * (328 / 3), 94),
      31.38 * .8 * 1.07,
    );
  }
  painter
    ..paintBox(canvas, const Rect.fromLTWH(10, 150, 340, 80), 22)
    ..paintPieceSlot(canvas, const Rect.fromLTWH(18, 158, 158, 64))
    ..paintPieceSlot(canvas, const Rect.fromLTWH(184, 158, 158, 64));
}

class _Sheet extends CustomPainter {
  const _Sheet(this.draw);

  final void Function(Canvas) draw;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = _token('bg'));
    canvas.scale(_zoom);
    draw(canvas);
  }

  @override
  bool shouldRepaint(_Sheet oldDelegate) => false;
}

Future<void> _expectSheet(
  WidgetTester tester,
  String name,
  Size size,
  void Function(Canvas) draw,
) async {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size * _zoom;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    Center(
      child: RepaintBoundary(
        child: CustomPaint(size: size * _zoom, painter: _Sheet(draw)),
      ),
    ),
  );

  await expectLater(
    find.byType(RepaintBoundary).first,
    matchesGoldenFile('goldens/onix_$name.png'),
  );
}

void main() {
  setUpAll(() async {
    final loader = FontLoader(HexaBlockTheme.fontFamily)
      ..addFont(rootBundle.load('assets/fonts/Geist-Regular.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Geist-SemiBold.ttf'));
    await loader.load();
  });

  testWidgets(
    'should_draw_the_sort_stacks_of_the_prototype_when_each_color_tops_a_stack',
    (tester) async {
      await _expectSheet(tester, 'sort', const Size(360, 110), _sort);
    },
  );

  testWidgets(
    'should_draw_the_merge_tiles_of_the_prototype_when_values_go_from_2_to_16384',
    (tester) async {
      await _expectSheet(tester, 'merge', const Size(360, 140), _merge);
    },
  );

  testWidgets(
    'should_draw_the_outlined_tiles_of_the_prototype_when_lines_and_fit_show_each_color',
    (tester) async {
      await _expectSheet(tester, 'lines', const Size(360, 125), _lines);
    },
  );

  testWidgets(
    'should_draw_the_board_plates_of_the_prototype_when_a_board_has_cells',
    (tester) async {
      await _expectSheet(tester, 'plates', const Size(360, 150), _plates);
    },
  );

  testWidgets(
    'should_draw_the_trays_of_the_prototype_when_sort_and_fit_offer_pieces',
    (tester) async {
      await _expectSheet(tester, 'trays', const Size(360, 240), _trays);
    },
  );
}
