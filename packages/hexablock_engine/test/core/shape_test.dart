import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/level_mother.dart';

void main() {
  test('should_cover_the_turned_cells_around_the_anchor_when_a_shape_is_rotated_and_placed', () {
    final shape = Shape(
      LevelMother.cells([
        [0, 0],
        [1, 0],
      ]).toSet(),
      HexTopology(),
    );

    final placed = shape.rotated(1).placedAt(LevelMother.at(2, 2));

    expect(placed, {LevelMother.at(2, 2), LevelMother.at(2, 3)});
    expect(shape.size, 2);
  });

  test('should_refuse_the_shape_when_its_cells_are_not_connected', () {
    void attempt() => Shape(
      LevelMother.cells([
        [0, 0],
        [2, 0],
      ]).toSet(),
      HexTopology(),
    );

    expect(attempt, throwsA(isA<InvalidValueError>()));
  });

  test('should_refuse_the_piece_when_its_id_is_negative', () {
    final shape = Shape({LevelMother.at(0, 0)}, HexTopology());

    void attempt() => FitPiece(id: -1, shape: shape);

    expect(attempt, throwsA(isA<InvalidValueError>()));
  });
}
