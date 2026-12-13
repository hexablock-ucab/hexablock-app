import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/game/fit_motion.dart';

/// A figure of three columns: x 0, 10 and 20 on screen.
const _cells = [
  [0, 0],
  [0, 1],
  [1, 0],
  [2, 0],
];

double _x(List<int> cell) => cell[0] * 10.0;

void main() {
  test('should_start_the_turn_sixty_degrees_back_and_end_straight_when_a_piece_rotates', () {
    final start = FitMotion.turnAt(Duration.zero, clockwise: true);
    final end = FitMotion.turnAt(FitMotion.turnLength, clockwise: true);
    final back = FitMotion.turnAt(Duration.zero, clockwise: false);

    expect((start, end, back), (-60, 0, 60));
  });

  test(
    'should_lift_and_light_the_figure_column_by_column_when_it_is_complete',
    () {
      final wave = FitWave(_cells, _x);

      final first = wave.cellAt(const [
        0,
        0,
      ], const Duration(milliseconds: 150));
      final secondEarly = wave.cellAt(const [
        1,
        0,
      ], const Duration(milliseconds: 175));
      final peak = wave.cellAt(const [0, 1], const Duration(milliseconds: 195));

      expect(wave.duration, const Duration(milliseconds: 430));
      expect((first.lift, first.light), (0, 0));
      expect((secondEarly.lift, secondEarly.light), (0, 0));
      expect(peak.lift, greaterThan(5));
      expect(peak.light, greaterThan(.8));
    },
  );

  test('should_only_light_the_figure_in_place_when_motion_is_reduced', () {
    final wave = FitWave(_cells, _x, reduced: true);

    final middle = wave.cellAt(const [2, 0], const Duration(milliseconds: 250));

    expect(wave.duration, const Duration(milliseconds: 350));
    expect(middle.lift, 0);
    expect(middle.light, closeTo(1, 1e-9));
  });
}
