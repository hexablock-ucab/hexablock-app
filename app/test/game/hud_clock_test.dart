import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/game/hud_clock.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';

void main() {
  SessionView game(
    int seconds, {
    bool runs = true,
    PhaseKind phase = PhaseKind.playing,
  }) => SessionView(
    BoardView(const []),
    const [],
    const [],
    phase,
    false,
    false,
    false,
    seconds,
    TrayUse.pickAndRotate,
    const [],
    isTimeRunning: runs,
  );

  test('should_count_each_second_once_when_the_game_is_ahead', () {
    final since = _Seconds();
    final clock = HudClock(since)..open(game(0));
    since.count = 5;

    clock.follow(game(6));
    since.count += 2;

    expect(clock.seconds, 8);
  });

  test('should_wait_when_the_time_of_the_game_does_not_run', () {
    final since = _Seconds();
    final clock = HudClock(since);

    clock.open(game(0, runs: false));

    expect(clock.isRunning, isFalse);
  });

  test('should_go_on_from_the_saved_time_when_a_game_continues', () {
    final since = _Seconds();
    final clock = HudClock(since)..open(game(22));

    since.count = 3;

    expect(clock.seconds, 25);
  });

  test('should_show_the_time_of_the_game_when_it_is_over', () {
    final since = _Seconds();
    final clock = HudClock(since)..open(game(0));
    since.count = 31;

    clock.follow(game(30, runs: false, phase: PhaseKind.won));

    expect((clock.seconds, clock.isRunning), (30, false));
  });
}

/// A stopwatch whose seconds the test sets.
class _Seconds implements Stopwatch {
  int count = 0;

  @override
  bool isRunning = false;

  @override
  Duration get elapsed => Duration(seconds: count);

  @override
  void start() => isRunning = true;

  @override
  void stop() => isRunning = false;

  @override
  void reset() => count = 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
