import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:test/test.dart';

Matcher _refusedWith(String check) =>
    throwsA(isA<InvalidValueError>().having((e) => e.check, 'check', check));

void main() {
  test('should_keep_the_values_of_its_gesture_when_each_intent_is_built', () {
    final drop = PlayerIntent.drop(2, [1, -1]);
    final swipe = PlayerIntent.swipe(4);
    final rotate = PlayerIntent.rotate(1);
    final rotateLeft = PlayerIntent.rotate(2, -1);

    expect(PlayerIntent.tap([0, 1]).gesture, Gesture.tap);
    expect(PlayerIntent.lift([0, 1]).cell, [0, 1]);
    expect(
      [drop.gesture, drop.slot, drop.cell],
      [
        Gesture.drop,
        2,
        [1, -1],
      ],
    );
    expect([swipe.gesture, swipe.direction], [Gesture.swipe, 4]);
    expect(
      [rotate.gesture, rotate.slot, rotate.steps, rotate.cell],
      [Gesture.rotate, 1, 1, <int>[]],
    );
    expect([rotateLeft.slot, rotateLeft.steps], [2, -1]);
  });

  test('should_refuse_the_rotation_when_its_steps_are_zero', () {
    void attempt() => PlayerIntent.rotate(0, 0);

    expect(attempt, _refusedWith('intent-steps'));
  });

  test('should_refuse_the_drop_when_its_slot_is_negative', () {
    void attempt() => PlayerIntent.drop(-1, [0, 0]);

    expect(attempt, _refusedWith('intent-slot'));
  });

  test('should_refuse_the_rotation_when_its_slot_is_negative', () {
    void attempt() => PlayerIntent.rotate(-1);

    expect(attempt, _refusedWith('intent-slot'));
  });

  test('should_refuse_the_swipe_when_its_direction_is_negative', () {
    void attempt() => PlayerIntent.swipe(-1);

    expect(attempt, _refusedWith('intent-direction'));
  });
}
