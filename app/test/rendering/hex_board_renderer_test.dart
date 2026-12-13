import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/rendering/hex_board_renderer.dart';
import 'package:hexablock_application/hexablock_application.dart';

const _red = {'red': Color(0xFF9C2F3F)};

Future<Uint8List> _pixelsOf(void Function(Canvas canvas) paint) async {
  final recorder = PictureRecorder();
  paint(Canvas(recorder));
  final image = await recorder.endRecording().toImage(200, 200);
  final bytes = await image.toByteData();
  return bytes!.buffer.asUint8List();
}

void main() {
  final renderer = HexBoardRenderer(20, const Offset(100, 100));
  final board = BoardView([
    for (final (q, r) in const [(0, 0), (1, 0), (0, 1), (-1, 1)])
      CellView([q, r], const [], '', const []),
  ]);

  test('should_find_each_cell_when_the_player_taps_its_centre', () {
    for (final cell in board.cells) {
      final centre = renderer.centreOf(cell.position);

      expect(renderer.hitsCell(centre, board), isTrue);
      expect(renderer.cellAt(centre, board), cell.position);
    }
  });

  test('should_miss_the_board_when_the_tap_falls_outside_every_cell', () {
    final far = renderer.centreOf(const [3, -3]);

    expect(renderer.hitsCell(far, board), isFalse);
  });

  test('should_follow_the_six_directions_when_the_player_swipes', () {
    expect(renderer.isSwipe(const Offset(5, 0)), isFalse);
    expect(renderer.directionOf(const Offset(30, 0)), 0);
    expect(renderer.directionOf(const Offset(15, -26)), 1);
    expect(renderer.directionOf(const Offset(-15, -26)), 2);
    expect(renderer.directionOf(const Offset(-30, 0)), 3);
    expect(renderer.directionOf(const Offset(-15, 26)), 4);
    expect(renderer.directionOf(const Offset(15, 26)), 5);
  });

  test(
    'should_show_the_symbol_when_a_piece_off_the_board_has_symbols',
    () async {
      final piece = PieceView(0, const [
        [0, 0],
      ], 'red');

      final plain = await _pixelsOf(
        (c) => renderer.paintPiece(c, piece, const Offset(100, 100), _red),
      );
      final marked = await _pixelsOf(
        (c) => renderer.paintPiece(
          c,
          piece,
          const Offset(100, 100),
          _red,
          symbols: true,
        ),
      );

      expect(marked, isNot(plain));
    },
  );

  test('should_keep_the_symbol_when_a_tile_is_apart_from_the_board', () async {
    const at = Offset(100, 100);

    final plain = await _pixelsOf(
      (c) => renderer.paintLooseTile(c, 'red', _red, at),
    );
    final marked = await _pixelsOf(
      (c) => renderer.paintLooseTile(c, 'red', _red, at, symbols: true),
    );

    expect(marked, isNot(plain));
  });
}
