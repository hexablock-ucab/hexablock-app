import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/game/tray_entry.dart';

void main() {
  test(
    'should_bring_the_pieces_in_one_after_another_when_the_tray_refills',
    () {
      const entry = TrayEntry(3);

      final looks = [
        for (final ms in [0, 100, 400])
          [
            for (var i = 0; i < 3; i++)
              entry.lookAt(Duration(milliseconds: ms), i),
          ],
      ];

      expect(entry.duration, const Duration(milliseconds: 400));
      expect(looks[0].map((look) => look.scale), everyElement(0));
      expect(looks[1][0].scale, greaterThan(looks[1][1].scale));
      expect(looks[1][2].scale, 0);
      expect(looks[2].map((look) => look.scale), everyElement(1));
      expect(looks[2].map((look) => look.opacity), everyElement(1));
    },
  );

  test('should_show_a_piece_twice_as_fast_as_it_grows_when_it_comes_in', () {
    const entry = TrayEntry(1);

    final look = entry.lookAt(const Duration(milliseconds: 60), 0);

    expect(look.scale, lessThan(1));
    expect(look.opacity, closeTo((2 * look.scale).clamp(0, 1), 1e-9));
  });
}
