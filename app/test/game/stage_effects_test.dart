import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/game/stage_effects.dart';
import 'package:hexablock_app/theme/onix_motion.dart';

const _red = Color(0xFFB0384A);
const _from = Offset(100, 600);
const _to = Offset(30, 90);

StageEffects _effects({bool reduced = false}) {
  final effects = StageEffects(const TestVSync(), random: math.Random(7))
    ..reduced = reduced;
  addTearDown(effects.dispose);
  return effects;
}

void main() {
  testWidgets('should_burn_out_the_particles_when_their_life_ends', (
    tester,
  ) async {
    final effects = _effects()..burst(_from, _red);
    await tester.pump();

    final born = effects.particleCount;
    await tester.pump(const Duration(milliseconds: 620));

    expect(born, 4);
    expect(effects.particleCount, 0);
  });

  testWidgets('should_take_the_orb_to_its_figure_when_it_flies', (
    tester,
  ) async {
    final effects = _effects();
    var arrived = false;
    unawaited(effects.orb(_from, _to, _red).then((_) => arrived = true));
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 225));
    final halfway = effects.orbsAt.single;
    await tester.pump(const Duration(milliseconds: 225));
    await tester.pump();

    expect(halfway.dy, inExclusiveRange(_to.dy, _from.dy));
    expect(arrived, isTrue);
    expect(effects.orbsAt, isEmpty);
  });

  testWidgets('should_raise_the_points_and_drop_them_when_they_float', (
    tester,
  ) async {
    final effects = _effects()..float(_from, '+5');
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 260));
    final rising = effects.floatsShown.single;
    await tester.pump(const Duration(milliseconds: 260));

    expect(rising.text, '+5');
    expect(
      rising.at.dy,
      inExclusiveRange(_from.dy - OnixMotion.plusRise, _from.dy),
    );
    expect(effects.floatsShown, isEmpty);
  });

  testWidgets('should_only_show_the_points_when_motion_is_reduced', (
    tester,
  ) async {
    final effects = _effects(reduced: true)
      ..burst(_from, _red)
      ..sparks(_from, 40, _red)
      ..float(_from, '+5');
    var arrived = false;
    unawaited(effects.orb(_from, _to, _red).then((_) => arrived = true));

    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(effects.particleCount, 0);
    expect(arrived, isTrue);
    expect(effects.floatsShown.single.at, _from);
    await tester.pump(const Duration(milliseconds: 100));
    expect(effects.floatsShown, isEmpty);
  });
}
