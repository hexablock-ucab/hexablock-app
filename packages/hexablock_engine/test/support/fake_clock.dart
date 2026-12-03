import 'package:hexablock_engine/hexablock_engine.dart';

/// A hand-written double of [IClock] (AGENTS.md §5): the time stands still
/// until the test advances it, always in UTC.
class FakeClock implements IClock {
  /// A clock that starts at [start], or at 2026-12-02 00:00 UTC.
  FakeClock([DateTime? start])
    : _now = (start ?? DateTime.utc(2026, 12, 2)).toUtc();

  DateTime _now;

  @override
  DateTime get now => _now;

  /// Moves the time forward by [by].
  void advance(Duration by) {
    _now = _now.add(by);
  }
}
