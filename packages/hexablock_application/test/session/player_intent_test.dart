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
    final rotateLeft = PlayerIntent.rotate(1, -1);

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
    expect([rotateLeft.slot, rotateLeft.steps], [1, -1]);
  });

  test('should_refuse_the_intent_when_a_slot_or_a_direction_is_negative', () {
    expect(() => PlayerIntent.drop(-1, [0, 0]), _refusedWith('intent-slot'));
    expect(() => PlayerIntent.rotate(-1), _refusedWith('intent-slot'));
    expect(() => PlayerIntent.rotate(0, 0), _refusedWith('intent-steps'));
    expect(() => PlayerIntent.swipe(-1), _refusedWith('intent-direction'));
  });
}
