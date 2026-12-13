import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/platform/game_feedback.dart';
import 'package:hexablock_app/platform/haptic_device.dart';
import 'package:hexablock_app/platform/phone_vibration.dart';

void main() {
  test('should_feel_every_second_tile_when_a_block_moves', () {
    final device = _FeltTouches();
    final feedback = GameFeedback([
      PhoneVibration(device, hapticsOn: () => true),
    ]);

    for (var tile = 0; tile < 4; tile++) {
      feedback.give(GameMoment.tileLands, step: tile);
    }

    expect(device.felt, List.filled(2, TouchStrength.light));
  });

  test('should_feel_nothing_when_the_vibration_is_off', () {
    final device = _FeltTouches();

    GameFeedback([PhoneVibration(device, hapticsOn: () => false)])
        .give(GameMoment.drop);

    expect(device.felt, isEmpty);
  });

  testWidgets('should_ask_the_system_for_a_haptic_when_on_an_iphone', (
    tester,
  ) async {
    final asked = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        asked.add(call.arguments);
        return null;
      },
    );

    const SystemHaptics().touch(TouchStrength.heavy);

    expect(asked, ['HapticFeedbackType.heavyImpact']);
  });
}

class _FeltTouches implements IHapticDevice {
  final List<TouchStrength> felt = [];

  @override
  void touch(TouchStrength strength) => felt.add(strength);
}
