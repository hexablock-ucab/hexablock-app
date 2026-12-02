import 'package:test/test.dart';

import '../support/board_mother.dart';
import '../support/level_mother.dart';

void main() {
  group('Coordinate', () {
    test('should_refuse_the_coordinate_with_check_coordinate_empty_when_it_has_no_component', () {
      void attempt() => BoardMother.raw([]);

      expect(attempt, throwsCheck('coordinate-empty'));
    });

    test('should_be_equal_when_two_coordinates_hold_the_same_components', () {
      final a = BoardMother.at(2, -1);

      final b = BoardMother.raw([2, -1]);

      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect([a.dimension, a.component(0), a.component(1)], [2, 2, -1]);
      expect(a == BoardMother.raw([2, -1, 0]), isFalse);
    });
  });

  group('HexTopology', () {
    test('should_map_q_r_to_minus_r_q_plus_r_when_a_cell_turns_one_step', () {
      final hex = BoardMother.hex();

      final turned = hex.rotate(BoardMother.at(2, -1), 1);

      expect(turned, BoardMother.at(1, 1));
      expect(hex.rotate(BoardMother.at(2, -1), 6), BoardMother.at(2, -1));
      expect(hex.rotate(BoardMother.at(2, -1), -1), BoardMother.at(1, -2));
    });

    test(
      'should_hold_19_cells_in_fixed_order_when_the_regular_shape_has_radius_2',
      () {
        final hex = BoardMother.hex();

        final ordered = hex.inFixedOrder(hex.regularShape(2));

        expect(ordered, hasLength(19));
        expect(
          ordered.take(4),
          BoardMother.cells([
            [0, -2],
            [1, -2],
            [2, -2],
            [-1, -1],
          ]),
        );
        expect(ordered.last, BoardMother.at(0, 2));
      },
    );

    test(
      'should_give_no_cell_when_the_regular_shape_has_a_negative_radius',
      () {
        final hex = BoardMother.hex();

        final shape = hex.regularShape(-1);

        expect(shape, isEmpty);
      },
    );

    test(
      'should_name_six_directions_and_three_axes_when_the_topology_is_hex',
      () {
        final hex = BoardMother.hex();

        final steps = [
          for (var d = 0; d < hex.directionCount; d++)
            hex.step(BoardMother.at(0, 0), d),
        ];

        expect(hex.id, 'hex');
        expect(hex.axisCount, 3);
        expect(
          steps,
          BoardMother.cells([
            [1, 0],
            [1, -1],
            [0, -1],
            [-1, 0],
            [-1, 1],
            [0, 1],
          ]),
        );
        expect(steps, hex.neighborsOf(BoardMother.at(0, 0)));
      },
    );

    test('should_refuse_the_step_when_the_direction_is_outside_the_six', () {
      final hex = BoardMother.hex();

      void attempt() => hex.step(BoardMother.at(0, 0), 6);

      expect(attempt, throwsArgumentError);
    });

    test(
      'should_refuse_the_query_when_the_coordinate_has_three_components',
      () {
        final hex = BoardMother.hex();

        void attempt() => hex.neighborsOf(BoardMother.raw([0, 0, 0]));

        expect(attempt, throwsArgumentError);
        expect(hex.isValid(BoardMother.raw([0, 0, 0])), isFalse);
      },
    );

    test('should_refuse_the_row_query_when_the_axis_is_outside_the_three', () {
      final hex = BoardMother.hex();

      void attempt() => hex.rowsAlong(3, {BoardMother.at(0, 0)});

      expect(attempt, throwsArgumentError);
    });

    test('should_split_the_cells_into_straight_runs_when_rows_are_asked_along_an_axis', () {
      final hex = BoardMother.hex();
      final cells = BoardMother.cells([
        [2, 0],
        [0, 0],
        [1, 0],
        [4, 0],
        [0, 1],
      ]).toSet();

      final rows = hex.rowsAlong(0, cells);

      expect(rows, [
        BoardMother.cells([
          [0, 0],
          [1, 0],
          [2, 0],
        ]),
        BoardMother.cells([
          [4, 0],
        ]),
        BoardMother.cells([
          [0, 1],
        ]),
      ]);
    });

    test('should_list_the_cells_nearest_the_edge_first_when_ordered_towards_a_direction', () {
      final hex = BoardMother.hex();
      final cells = BoardMother.cells([
        [0, 0],
        [-1, 0],
        [1, 0],
        [0, 1],
        [0, -1],
      ]);

      final ordered = hex.orderedTowards(0, cells);

      expect(
        ordered,
        BoardMother.cells([
          [1, 0],
          [0, 1],
          [0, 0],
          [0, -1],
          [-1, 0],
        ]),
      );
    });
  });

  group('TopologyRegistry', () {
    test('should_refuse_the_topology_with_check_topology_repeated_when_its_id_is_already_registered', () {
      final registry = LevelMother.topologies();

      void attempt() => registry.register(LevelMother.hex());

      expect(attempt, throwsCheck('topology-repeated'));
    });

    test('should_refuse_the_id_with_check_board_topology_when_the_topology_is_not_registered', () {
      final registry = LevelMother.topologies();

      void attempt() => registry.resolve('square');

      expect(attempt, throwsCheck('board.topology'));
      expect(registry.isRegistered('square'), isFalse);
    });

    test('should_answer_the_registered_topology_when_its_id_is_resolved', () {
      final registry = LevelMother.topologies();

      final topology = registry.resolve('hex');

      expect(topology.id, 'hex');
      expect(registry.isRegistered('hex'), isTrue);
    });
  });

  group('Shape', () {
    test('should_cover_the_turned_cells_around_the_anchor_when_a_shape_is_rotated_and_placed', () {
      final shape = BoardMother.shape([
        [0, 0],
        [1, 0],
      ]);

      final placed = shape.rotated(1).placedAt(BoardMother.at(2, 2));

      expect(placed, {BoardMother.at(2, 2), BoardMother.at(2, 3)});
      expect(shape.size, 2);
      expect(shape.cells, {BoardMother.at(0, 0), BoardMother.at(1, 0)});
    });

    test('should_refuse_the_shape_with_check_shape_disconnected_when_its_cells_do_not_touch', () {
      void attempt() => BoardMother.shape([
        [0, 0],
        [2, 0],
      ]);

      expect(attempt, throwsCheck('shape-disconnected'));
    });

    test(
      'should_refuse_the_shape_with_check_shape_empty_when_it_has_no_cell',
      () {
        void attempt() => BoardMother.shape([]);

        expect(attempt, throwsCheck('shape-empty'));
      },
    );

    test('should_refuse_the_shape_with_check_shape_cell_when_a_cell_is_not_valid_in_the_topology', () {
      void attempt() => BoardMother.shape([
        [0, 0],
        [1, 0, 0],
      ]);

      expect(attempt, throwsCheck('shape-cell'));
    });

    test(
      'should_have_a_hole_when_a_ring_of_six_cells_surrounds_an_empty_center',
      () {
        final ring = BoardMother.shape([
          [1, 0],
          [1, -1],
          [0, -1],
          [-1, 0],
          [-1, 1],
          [0, 1],
        ]);

        final hasHoles = ring.hasHoles;

        expect(hasHoles, isTrue);
      },
    );

    test('should_have_no_hole_when_the_shape_is_a_straight_line', () {
      final line = BoardMother.shape([
        [0, 0],
        [1, 0],
        [2, 0],
        [3, 0],
      ]);

      final hasHoles = line.hasHoles;

      expect(hasHoles, isFalse);
    });

    test('should_have_no_hole_when_a_ring_is_open_on_one_side', () {
      final arc = BoardMother.shape([
        [1, 0],
        [1, -1],
        [0, -1],
        [-1, 0],
        [-1, 1],
      ]);

      final hasHoles = arc.hasHoles;

      expect(hasHoles, isFalse);
    });
  });
}
