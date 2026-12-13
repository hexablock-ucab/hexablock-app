import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/launch/splash_motion.dart';

// The timeline of the loading screen (spec 6.8).
void main() {
  Duration ms(int value) => Duration(milliseconds: value);
  const motion = SplashMotion();

  test('should_start_empty_when_the_app_has_just_opened', () {
    expect(motion.leftAt(ms(0)), 0);
    expect(motion.rightAt(ms(0)), 0);
    expect(motion.barAt(ms(0)), 0);
    expect(motion.nameAt(ms(0)), 0);
  });

  test('should_bring_the_left_column_first_when_the_mark_comes_in', () {
    expect(motion.leftAt(ms(200)), greaterThan(motion.rightAt(ms(200))));
    expect(motion.leftAt(ms(340)), 1);
    expect(motion.rightAt(ms(430)), 1);
  });

  test('should_drop_the_bar_and_name_it_when_the_columns_are_in', () {
    expect(motion.barAt(ms(360)), 0);
    expect(motion.barAt(ms(560)), 1);
    expect(motion.nameAt(ms(620)), 1);
  });

  test('should_leave_at_1300_ms_when_the_app_is_ready', () {
    expect(motion.isOver(ms(1299), ready: true), isFalse);
    expect(motion.isOver(ms(1300), ready: true), isTrue);
  });

  test('should_stay_and_show_the_segments_when_the_app_still_loads', () {
    expect(motion.isOver(ms(2000), ready: false), isFalse);
    expect(motion.waits(ms(999), ready: false), isFalse);
    expect(motion.waits(ms(1000), ready: false), isTrue);
    expect(motion.waits(ms(1100), ready: true), isFalse);
  });

  test('should_show_the_whole_mark_at_once_when_motion_is_reduced', () {
    const still = SplashMotion(reduced: true);

    expect(still.leftAt(ms(0)), 1);
    expect(still.rightAt(ms(0)), 1);
    expect(still.barAt(ms(0)), 1);
    expect(still.nameAt(ms(0)), 1);
    expect(still.sheenAt(ms(700)), isNull);
  });
}
