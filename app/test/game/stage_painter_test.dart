import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/game/stack_cascade.dart';
import 'package:hexablock_app/game/stage_layout.dart';
import 'package:hexablock_app/game/stage_painter.dart';
import 'package:hexablock_app/rendering/hex_board_renderer.dart';
import 'package:hexablock_app/rendering/onix/tile_look.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

const _back = [0, 0];
const _front = [0, 1];
const _tall = 6;
const _colors = {'red': Color(0xFFCC2233), 'blue': Color(0xFF2244CC)};

/// A red tile in motion behind or before a tall blue stack, which is one row
/// in front of it and hides its lower right part.
void main() {
  test('should_stay_behind_the_stack_in_front_when_a_block_leaves', () async {
    final seen = await _colorAtTheOverlap(
      loose: [
        (fill: 'red', at: _back, level: 0, light: 0, scale: 1, opacity: 1),
      ],
    );

    expect(seen, _isBlue);
  });

  test('should_stay_behind_the_stack_in_front_when_a_tile_lands', () async {
    final seen = await _colorAtTheOverlap(flights: [_flight(_side, _back, 1)]);

    expect(seen, _isBlue);
  });

  test('should_pass_before_the_stack_it_leaves_when_a_tile_flies', () async {
    final seen = await _colorAtTheOverlap(
      flights: [_flight(_front, _back, .01, fromLevel: _tall)],
      at: _tall,
    );

    expect(seen, _isRed);
  });
}

const _side = [-1, 0];

FlyingTile _flight(
  List<int> from,
  List<int> to,
  double progress, {
  int fromLevel = 0,
}) => (
  fill: 'red',
  from: from,
  fromLevel: fromLevel,
  to: to,
  toLevel: 0,
  peakFrom: fromLevel,
  peakTo: 0,
  progress: progress,
);

final _isBlue = predicate<Color>((c) => c.b > c.r, 'is blue');
final _isRed = predicate<Color>((c) => c.r > c.b, 'is red');

/// The color where the tile and the front stack overlap: on the side of the
/// stack, or over the tile at level [at] of it.
Future<Color> _colorAtTheOverlap({
  List<LooseTile> loose = const [],
  List<FlyingTile> flights = const [],
  int? at,
}) async {
  const size = Size(300, 300);
  final board = BoardView([
    CellView(_back, const [], '', const []),
    CellView(_side, const [], '', const []),
    CellView(_front, List.filled(_tall, 'blue'), '', const []),
  ]);
  final layout = StageLayout.of(
    HexBoardRenderer(1, Offset.zero, look: const StackTileLook()),
    board,
    const [],
    0,
    TrayUse.none,
    HexTopology(),
    size,
  );
  final recorder = ui.PictureRecorder();
  StagePainter(
    layout: layout,
    board: board,
    palette: _colors,
    symbols: false,
    cascade: (board: board, flights: flights, loose: loose),
  ).paint(Canvas(recorder), size);
  final image = await recorder.endRecording().toImage(300, 300);
  final bytes = (await image.toByteData())!;

  final renderer = layout.board;
  final point = at == null
      ? Offset(
          renderer.centreOf(_front).dx - .5 * renderer.cellSize,
          renderer.stackTileCentre(_back, 0).dy + .1 * renderer.cellSize,
        )
      : renderer.stackTileCentre(_front, at);
  final i = 4 * (point.dy.round() * 300 + point.dx.round());
  return Color.fromARGB(
    bytes.getUint8(i + 3),
    bytes.getUint8(i),
    bytes.getUint8(i + 1),
    bytes.getUint8(i + 2),
  );
}
