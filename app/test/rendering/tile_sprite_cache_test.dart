import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/rendering/hex_board_renderer.dart';
import 'package:hexablock_app/rendering/onix/tile_look.dart';
import 'package:hexablock_app/rendering/onix/tile_sprite_cache.dart';
import 'package:hexablock_app/theme/design_tokens.g.dart';
import 'package:hexablock_application/hexablock_application.dart';

final Map<String, ui.Color> _palette = {
  for (final key in ['red', 'orange', 'yellow', 'green', 'cyan', 'violet'])
    key: ui.Color(designColorsByTheme['dark']!['tile-$key']!),
};

BoardView _sortBoard() => BoardView([
  for (var r = -2; r <= 2; r++)
    for (var q = -2; q <= 2; q++)
      if ((q + r).abs() <= 2)
        (q + r).isEven
            ? CellView([q, r], const ['red', 'cyan', 'cyan'], '2', const [])
            : CellView([q, r], const [], '', const []),
]);

void _paintFrames(HexBoardRenderer renderer, BoardView board, int frames) {
  for (var i = 0; i < frames; i++) {
    final recorder = ui.PictureRecorder();
    renderer.paint(ui.Canvas(recorder), board, _palette, false);
    recorder.endRecording().dispose();
  }
}

void main() {
  test(
    'should_record_each_tile_once_when_a_sort_board_is_painted_every_frame',
    () {
      final sprites = TileSpriteCache(density: 3);
      final renderer = HexBoardRenderer(
        1,
        ui.Offset.zero,
        look: const StackTileLook(),
        sprites: sprites,
      ).fitted(_sortBoard(), const ui.Size(390, 500));
      _paintFrames(renderer, _sortBoard(), 1);
      final afterFirstFrame = sprites.recordings;

      _paintFrames(renderer, _sortBoard(), 60);

      expect(afterFirstFrame, greaterThan(0));
      expect(sprites.recordings, afterFirstFrame);
    },
  );

  test(
    'should_share_the_sprites_when_the_board_is_fitted_again_to_the_same_size',
    () {
      final sprites = TileSpriteCache(density: 3);
      final base = HexBoardRenderer(
        1,
        ui.Offset.zero,
        look: NumberTileLook(),
        sprites: sprites,
      );
      final board = BoardView([
        CellView(const [0, 0], const ['merge-2'], '2', const []),
        CellView(const [1, 0], const ['merge-2048'], '2048', const []),
      ]);
      _paintFrames(base.fitted(board, const ui.Size(390, 500)), board, 1);
      final afterFirstLayout = sprites.recordings;

      _paintFrames(base.fitted(board, const ui.Size(390, 500)), board, 1);

      expect(sprites.recordings, afterFirstLayout);
    },
  );

  test('should_draw_images_at_the_density_and_a_quarter_when_the_cache_records_a_tile', () {
    final sprites = TileSpriteCache(density: 2);

    expect(sprites.resolution, 2.5);
  });
}
