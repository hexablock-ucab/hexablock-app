import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/rendering/onix/hex_geometry.dart';

void main() {
  test(
    'should_place_the_six_corners_point_up_when_the_camera_squashes_the_height',
    () {
      final corners = HexGeometry.vertices(
        Offset.zero,
        10,
        HexGeometry.boardSquash,
      );

      expect(corners, hasLength(6));
      expect(corners[0].dx, closeTo(0, 1e-9));
      expect(corners[0].dy, closeTo(-9, 1e-9));
      expect(corners[1].dx, closeTo(8.660254, 1e-6));
      expect(corners[1].dy, closeTo(-4.5, 1e-9));
      expect(corners[3].dx, closeTo(0, 1e-9));
      expect(corners[3].dy, closeTo(9, 1e-9));
    },
  );

  test('should_round_each_corner_with_five_points_when_a_shape_has_a_corner_radius', () {
    final shape = HexGeometry.shape(
      Offset.zero,
      10,
      HexGeometry.sortSquash,
      1.4,
    );
    final edges = HexGeometry.edgesOf(shape);

    expect(shape, hasLength(30));
    expect(edges.right, hasLength(8));
    expect(edges.left, hasLength(8));
    expect(edges.lower, hasLength(15));
    expect(edges.upper, hasLength(15));
    expect(edges.lower.first, shape[10]);
    expect(edges.upper.first, shape[25]);
  });

  test('should_place_a_cell_one_and_a_half_radii_lower_per_row_when_the_camera_squashes_rows', () {
    final centre = HexGeometry.axialToPixel(
      const Offset(100, 50),
      20,
      0.8,
      1,
      2,
    );

    expect(centre.dx, closeTo(100 + 20 * 1.7320508 * 2, 1e-4));
    expect(centre.dy, closeTo(50 + 1.5 * 20 * 0.8 * 2, 1e-9));
  });

  test('should_find_the_same_cell_when_a_pixel_goes_back_to_axial', () {
    const origin = Offset(180, 240);
    for (final squash in [HexGeometry.sortSquash, HexGeometry.boardSquash]) {
      for (var r = -4; r <= 4; r++) {
        for (var q = -4; q <= 4; q++) {
          final centre = HexGeometry.axialToPixel(origin, 26, squash, q, r);
          final nudged = centre + const Offset(5, -4);

          expect(HexGeometry.pixelToAxial(nudged, origin, 26, squash), (q, r));
        }
      }
    }
  });

  test(
    'should_paint_rows_top_to_bottom_and_left_to_right_when_cells_are_ordered',
    () {
      final cells = HexGeometry.ordered(const [
        (1, 0),
        (0, 1),
        (-1, 0),
        (2, -1),
      ]);

      expect(cells, const [(2, -1), (-1, 0), (1, 0), (0, 1)]);
    },
  );

  test('should_list_the_six_neighbours_in_the_prototype_order_when_asked', () {
    expect(HexGeometry.neighbours, const [
      (1, -1),
      (1, 0),
      (0, 1),
      (-1, 1),
      (-1, 0),
      (0, -1),
    ]);
  });
}
