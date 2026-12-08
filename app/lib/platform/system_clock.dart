import 'package:hexablock_engine/hexablock_engine.dart';

/// The phone's clock behind the clock port, in UTC (NFR-05).
class SystemClock implements IClock {
  /// The clock.
  const SystemClock();

  @override
  DateTime get now => DateTime.now().toUtc();
}
