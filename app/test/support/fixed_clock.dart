import 'package:hexablock_engine/hexablock_engine.dart';

/// Deterministic [IClock] double for widget tests (NFR-05).
class FixedClock implements IClock {
  /// Creates a clock fixed at [now].
  const FixedClock(this.now);

  @override
  final DateTime now;
}
