import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/platform/game_feedback.dart';
import 'package:hexablock_app/platform/phone_vibration.dart';

void main() {
  testWidgets('should_feel_every_second_tile_when_a_block_moves', (
    tester,
  ) async {
    final felt = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        felt.add(call.arguments);
        return null;
      },
    );
    final feedback = GameFeedback([PhoneVibration(hapticsOn: () => true)]);

    for (var tile = 0; tile < 4; tile++) {
      feedback.give(GameMoment.tileLands, step: tile);
    }

    expect(felt, List.filled(2, 'HapticFeedbackType.lightImpact'));
  });
}
