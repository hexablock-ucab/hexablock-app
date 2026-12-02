import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

import '../support/level_mother.dart';

void main() {
  test('should_map_q_r_to_minus_r_q_plus_r_when_a_cell_turns_one_step', () {
    final hex = HexTopology();

    final turned = hex.rotate(LevelMother.at(2, -1), 1);

    expect(turned, LevelMother.at(1, 1));
    expect(hex.rotate(LevelMother.at(2, -1), 6), LevelMother.at(2, -1));
  });

  test('should_hold_19_cells_when_the_regular_region_has_radius_2', () {
    final hex = HexTopology();

    final board = hex.regularShape(2);

    expect(board, hasLength(19));
    expect(hex.inFixedOrder(board).first, LevelMother.at(0, -2));
  });

  test('should_refuse_a_second_topology_when_its_id_is_already_registered', () {
    final registry = LevelMother.topologies();

    void attempt() => registry.register(HexTopology());

    expect(attempt, throwsA(isA<InvalidValueError>()));
  });
}
