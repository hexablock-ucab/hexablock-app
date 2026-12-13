import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/game/defeat_motion.dart';

// The timeline of a lost game (spec 7.6).
void main() {
  Duration ms(int value) => Duration(milliseconds: value);
  const motion = DefeatMotion();
  const centre = [0, 0];
  const corner = [3, -3];

  test('should_keep_the_tiles_lit_when_the_game_has_just_ended', () {
    expect(motion.spentAt(ms(150), centre), 0);
  });

  test('should_darken_from_the_centre_out_when_time_passes', () {
    // The corner is three steps away: 105 ms behind the centre.
    expect(motion.spentAt(ms(410), centre), closeTo(.5, .02));
    expect(motion.spentAt(ms(515), corner), closeTo(.5, .02));
    expect(motion.spentAt(ms(775), corner), 1);
  });

  test('should_show_the_message_when_the_tiles_are_turning', () {
    expect(motion.messageAt(ms(520)), 0);
    expect(motion.messageAt(ms(800)), 1);
  });

  test('should_turn_the_tray_off_last_when_the_board_is_dark', () {
    expect(motion.trayAt(ms(570)), 0);
    expect(motion.trayAt(ms(1090)), 1);
  });

  test('should_bring_the_sheet_at_1700_ms_when_the_game_is_lost', () {
    expect(motion.length, ms(1700));
  });

  test('should_darken_all_at_once_when_motion_is_reduced', () {
    const still = DefeatMotion(reduced: true);

    expect(still.spentAt(ms(320), centre), 1);
    expect(still.spentAt(ms(320), corner), 1);
    expect(still.messageAt(ms(320)), 1);
    expect(still.rises, isFalse);
    expect(still.length, ms(1400));
  });
}
