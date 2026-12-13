import 'dart:io';

import 'package:flutter/animation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/theme/onix_motion.dart';

void main() {
  test('should_match_spec_cubic_curves_when_reading_onix_motion_curves', () {
    expect(OnixMotion.linear, Curves.linear);
    expect(OnixMotion.easeOutCubic, Curves.easeOutCubic);
    expect(OnixMotion.easeInCubic, Curves.easeInCubic);
    expect(OnixMotion.easeInOutCubic, Curves.easeInOutCubic);
    expect(OnixMotion.easeInQuad, Curves.easeInQuad);
    expect(OnixMotion.easeOutBack, Curves.easeOutBack);
    expect(OnixMotion.easeOutQuint, Curves.easeOutQuint);

    // Verify exact Cubic control points from §4.1.
    const outCubic = OnixMotion.easeOutCubic as Cubic;
    expect(
      [outCubic.a, outCubic.b, outCubic.c, outCubic.d],
      [0.215, 0.61, 0.355, 1.0],
    );
    const inCubic = OnixMotion.easeInCubic as Cubic;
    expect(
      [inCubic.a, inCubic.b, inCubic.c, inCubic.d],
      [0.55, 0.055, 0.675, 0.19],
    );
    const inOutCubic = OnixMotion.easeInOutCubic as Cubic;
    expect(
      [inOutCubic.a, inOutCubic.b, inOutCubic.c, inOutCubic.d],
      [0.645, 0.045, 0.355, 1.0],
    );
    const inQuad = OnixMotion.easeInQuad as Cubic;
    expect([inQuad.a, inQuad.b, inQuad.c, inQuad.d], [0.55, 0.085, 0.68, 0.53]);
    const outBack = OnixMotion.easeOutBack as Cubic;
    expect(
      [outBack.a, outBack.b, outBack.c, outBack.d],
      [0.175, 0.885, 0.32, 1.275],
    );
    const outQuint = OnixMotion.easeOutQuint as Cubic;
    expect(
      [outQuint.a, outQuint.b, outQuint.c, outQuint.d],
      [0.23, 1.0, 0.32, 1.0],
    );
  });

  test('should_match_spec_timings_when_reading_onix_motion_constants', () {
    final expectedMs = <String, (Duration, int)>{
      'screen': (OnixMotion.screen, 200),
      'sheetIn': (OnixMotion.sheetIn, 280),
      'sheetOut': (OnixMotion.sheetOut, 180),
      'lift': (OnixMotion.lift, 120),
      'hover': (OnixMotion.hover, 90),
      'drop': (OnixMotion.drop, 150),
      'back': (OnixMotion.back, 220),
      'trayIn': (OnixMotion.trayIn, 220),
      'trayStagger': (OnixMotion.trayStagger, 90),
      'plus': (OnixMotion.plus, 520),
      'roll': (OnixMotion.roll, 600),
      'punch': (OnixMotion.punch, 220),
      'orb': (OnixMotion.orb, 450),
      'orbMerge': (OnixMotion.orbMerge, 380),
      'orbStagger': (OnixMotion.orbStagger, 100),
      'sortFly': (OnixMotion.sortFly, 260),
      'sortStagger': (OnixMotion.sortStagger, 45),
      'sortAntic': (OnixMotion.sortAntic, 200),
      'sortTile': (OnixMotion.sortTile, 110),
      'sortStep': (OnixMotion.sortStep, 60),
      'sortFade': (OnixMotion.sortFade, 160),
      'lineLand': (OnixMotion.lineLand, 160),
      'lineLandStagger': (OnixMotion.lineLandStagger, 15),
      'lineFlash': (OnixMotion.lineFlash, 80),
      'lineStep': (OnixMotion.lineStep, 30),
      'lineShrink': (OnixMotion.lineShrink, 180),
      'hitStop': (OnixMotion.hitStop, 60),
      'shake': (OnixMotion.shake, 140),
      'labelIn': (OnixMotion.labelIn, 160),
      'labelHold': (OnixMotion.labelHold, 500),
      'labelOut': (OnixMotion.labelOut, 260),
      'mSlide': (OnixMotion.mSlide, 120),
      'mBump': (OnixMotion.mBump, 180),
      'mHit': (OnixMotion.mHit, 25),
      'mStagger': (OnixMotion.mStagger, 25),
      'mSpawnDelay': (OnixMotion.mSpawnDelay, 80),
      'mSpawn': (OnixMotion.mSpawn, 180),
      'mRing': (OnixMotion.mRing, 360),
      'undo': (OnixMotion.undo, 200),
      'toast': (OnixMotion.toast, 2400),
      'fRot': (OnixMotion.fRot, 160),
      'fSnap': (OnixMotion.fSnap, 140),
      'fSheen': (OnixMotion.fSheen, 280),
      'fWaitWin': (OnixMotion.fWaitWin, 150),
      'fWaveStep': (OnixMotion.fWaveStep, 30),
      'fWaveCell': (OnixMotion.fWaveCell, 220),
      'winDelay': (OnixMotion.winDelay, 300),
      'starIn': (OnixMotion.starIn, 320),
      'starStagger': (OnixMotion.starStagger, 260),
      'scoreCount': (OnixMotion.scoreCount, 900),
      'loseSheet': (OnixMotion.loseSheet, 1700),
      'hudStar': (OnixMotion.hudStar, 240),
      'hintWait': (OnixMotion.hintWait, 6000),
      'hintCycle': (OnixMotion.hintCycle, 2400),
      'hintGap': (OnixMotion.hintGap, 1600),
      'hintRearm': (OnixMotion.hintRearm, 20000),
      'syncSpin': (OnixMotion.syncSpin, 1200),
      'clockTick': (OnixMotion.clockTick, 1000),
    };

    for (final entry in expectedMs.entries) {
      expect(
        entry.value.$1.inMilliseconds,
        entry.value.$2,
        reason: 'OnixMotion.${entry.key} does not match spec §4.2',
      );
    }
    expect(OnixMotion.liftY, 56);
    expect(OnixMotion.liftElev, 0.9);
    expect(OnixMotion.liftScale, 1.04);
    expect(OnixMotion.plusRise, 28);
    expect(OnixMotion.sortArc, 0.75);
    expect(OnixMotion.shakeAmp, 3);
    expect(OnixMotion.fWaveLift, 6);
    expect(OnixMotion.hintMax, 3);
    expect(OnixMotion.swipeMin, 24);
  });

  test('should_have_no_literal_duration_in_app_lib_when_outside_onix_motion', () {
    final libDir = Directory('lib');
    final literalDuration = RegExp(r'\bDuration\s*\(');
    final offenders = <String>[];

    for (final entity in libDir.listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) {
        continue;
      }
      final normalized = entity.path.replaceAll('\\', '/');
      if (normalized.endsWith('/theme/onix_motion.dart')) {
        continue;
      }
      final lines = entity.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (literalDuration.hasMatch(lines[i])) {
          offenders.add('$normalized:${i + 1}: ${lines[i].trim()}');
        }
      }
    }

    expect(
      offenders,
      isEmpty,
      reason:
          'Literal Duration(...) found outside OnixMotion:\n${offenders.join('\n')}',
    );
  });
}
