import '../errors/invalid_value_error.dart';
import 'game_end.dart';

/// What a finished game measured, for its progress model: its end and its
/// statistics as key → value pairs the engine never interprets (C-19e, P-1).
///
/// The rules of each variant choose the keys; only that variant's progress
/// model and the screen's labels read them. A fifth variant with another
/// kind of result adds keys, not fields.
class GameOutcome {
  /// Creates the outcome: every key of [stats] is a lowercase name (check
  /// `stat-key`) and every value is >= 0 (check `stat-value`).
  GameOutcome(GameEnd end, Map<String, int> stats)
    : _end = end,
      _stats = Map.unmodifiable(stats) {
    for (final entry in _stats.entries) {
      if (!_keyPattern.hasMatch(entry.key)) {
        throw InvalidValueError(
          'statistic "${entry.key}" is not a lowercase name',
          'stat-key',
        );
      }
      if (entry.value < 0) {
        throw InvalidValueError(
          'statistic "${entry.key}" is ${entry.value}, below 0',
          'stat-value',
        );
      }
    }
  }

  static final RegExp _keyPattern = RegExp(r'^[a-z][a-z0-9-]*$');

  final GameEnd _end;
  final Map<String, int> _stats;

  /// How the game ended.
  GameEnd get end => _end;

  /// The value of the statistic [key]; 0 for a statistic the game does not
  /// measure.
  int stat(String key) => _stats[key] ?? 0;

  /// Every statistic the game measured.
  Map<String, int> get stats => _stats;

  /// This outcome with the `seconds` of the timer capability, the one key
  /// the core writes (FIT-3); negative [seconds] are refused (`stat-value`).
  GameOutcome withSeconds(int seconds) =>
      GameOutcome(_end, {..._stats, 'seconds': seconds});

  @override
  String toString() => 'GameOutcome(${_end.name}, $_stats)';
}
