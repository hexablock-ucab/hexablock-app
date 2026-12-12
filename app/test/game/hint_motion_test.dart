import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/game/hint_motion.dart';

void main() {
  HintFrame? at(int ms, {bool reduced = false}) =>
      HintMotion(reduced: reduced).frameAt(Duration(milliseconds: ms));

  test('should_appear_slightly_larger_when_the_hint_starts', () {
    final frame = at(0)!;

    expect(frame.opacity, 0);
    expect(frame.scale, closeTo(1.1, 1e-9));
  });

  test('should_press_the_piece_with_a_ripple_when_the_hand_is_there', () {
    final frame = at(350)!;

    expect(frame.carried, 0);
    expect(frame.ripple, .5);
    expect(frame.ghost, .5);
    expect(frame.scale, closeTo(1 - .08 * .875, .005));
  });

  test('should_show_the_target_when_the_piece_is_almost_there', () {
    final frames = [at(450)!, at(950)!, at(1250)!];

    expect(frames[0].carried, 0);
    expect(frames[1].carried, closeTo(.517, .001));
    expect(frames[1].target, 0);
    expect(frames[2].target, greaterThan(.5));
    expect(frames.map((f) => f.ghost), [1, 1, 1]);
  });

  test('should_leave_the_target_marked_when_it_lets_the_piece_go', () {
    final frames = [at(1600)!, at(1750)!, at(2150)!];

    expect(frames.map((f) => f.carried), [1, 1, 1]);
    expect(frames.map((f) => f.ghost), [.5, 0, 0]);
    expect(frames.map((f) => f.target), [1, 1, 0]);
    expect(frames.last.opacity, 0);
  });

  test('should_show_three_cycles_and_pause_between_them_when_it_plays', () {
    final frames = [2500, 3999, 4350, 8350, 10500].map(at).toList();

    expect(frames.map((f) => f?.ripple), [null, null, .5, .5, null]);
    expect(const HintMotion().duration, const Duration(milliseconds: 10400));
  });

  test('should_stay_still_and_fade_when_motion_is_reduced', () {
    final frames = [
      for (final ms in [150, 1200, 2250]) at(ms, reduced: true)!,
    ];

    expect(frames.map((f) => f.carried), [0, 0, 0]);
    expect(frames.map((f) => f.opacity), [.5, 1, .5]);
    expect(frames.map((f) => f.target), [.5, 1, .5]);
  });
}
