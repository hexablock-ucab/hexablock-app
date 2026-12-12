import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/game/result_motion.dart';

// The reveal of the result sheet (spec §7.6, §8 `fin.ganar`).
void main() {
  Duration ms(int value) => Duration(milliseconds: value);

  test('should_light_the_stars_one_by_one_when_the_sheet_opens', () {
    final motion = ResultMotion(2);

    final lit = [
      for (final at in [299, 300, 559, 560, 2000])
        [for (var star = 0; star < 3; star++) motion.isLit(star, ms(at))],
    ];

    expect(lit, [
      [false, false, false],
      [true, false, false],
      [true, false, false],
      [true, true, false],
      [true, true, false],
    ]);
  });

  test('should_grow_past_its_size_and_settle_when_a_star_lights', () {
    final motion = ResultMotion(1);

    final scales = [
      for (final at in [300, 380, 620]) motion.scaleOf(0, ms(at)),
    ];

    expect(scales[0], closeTo(0, .001));
    expect(scales[1], greaterThan(1));
    expect(scales[2], 1);
  });

  test('should_count_the_score_up_when_the_sheet_opens', () {
    final motion = ResultMotion(3);

    final counts = [
      for (final at in [0, 300, 750, 1200]) motion.countOf(200, ms(at)),
    ];

    expect(counts, [0, 0, 175, 200]);
  });

  test('should_show_the_score_and_still_stars_when_motion_is_reduced', () {
    final motion = ResultMotion(3, reduced: true);

    final shown = (
      motion.countOf(200, Duration.zero),
      motion.scaleOf(0, ms(310)),
      motion.sparkOf(0, ms(310)),
    );

    expect(shown, (200, 1.0, 1.0));
  });
}
