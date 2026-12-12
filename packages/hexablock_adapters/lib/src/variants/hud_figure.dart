import 'package:hexablock_application/hexablock_application.dart';

/// Builds the figures of the HUD (spec §6.3) the presenters declare, one
/// factory per [FigureShape], so each presenter names only what changes.
abstract final class HudFigure {
  /// A figure shown as text, with the note [noteKey] under it when given.
  static StatLine plain(
    String labelKey,
    Object value, {
    String noteKey = '',
    Map<String, Object> noteArgs = const {},
  }) => (
    labelKey: labelKey,
    value: '$value',
    shape: FigureShape.plain,
    total: 0,
    clockLimit: 0,
    noteKey: noteKey,
    noteArgs: noteArgs,
  );

  /// The [points] of the game so far.
  static StatLine score(String labelKey, int points) => (
    labelKey: labelKey,
    value: '$points',
    shape: FigureShape.score,
    total: 0,
    clockLimit: 0,
    noteKey: '',
    noteArgs: const {},
  );

  /// [done] blocks of a goal of [goal].
  static StatLine goal(String labelKey, int done, int goal) => (
    labelKey: labelKey,
    value: '$done',
    shape: FigureShape.goal,
    total: goal,
    clockLimit: 0,
    noteKey: '',
    noteArgs: const {},
  );

  /// [inPlay] stars of three still in play; one more is lost once the clock
  /// passes [clockLimit] seconds (0 for a game without a time star).
  static StatLine stars(String labelKey, int inPlay, {int clockLimit = 0}) => (
    labelKey: labelKey,
    value: '$inPlay',
    shape: FigureShape.stars,
    total: 0,
    clockLimit: clockLimit,
    noteKey: '',
    noteArgs: const {},
  );

  /// The time played, counted by the screen, with an optional note.
  static StatLine clock(
    String labelKey, {
    String noteKey = '',
    Map<String, Object> noteArgs = const {},
  }) => (
    labelKey: labelKey,
    value: '',
    shape: FigureShape.clock,
    total: 0,
    clockLimit: 0,
    noteKey: noteKey,
    noteArgs: noteArgs,
  );

  /// The best score, at least [score], the score of this game.
  static StatLine best(String labelKey, int score) => (
    labelKey: labelKey,
    value: '$score',
    shape: FigureShape.best,
    total: 0,
    clockLimit: 0,
    noteKey: '',
    noteArgs: const {},
  );

  /// [seconds] as m:ss, the way the HUD writes a time.
  static String time(int seconds) =>
      '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
}
