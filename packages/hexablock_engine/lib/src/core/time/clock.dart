/// The current time in UTC (output port declared in the domain, because the
/// stopwatch calls it; NFR-05, FIT-5, C-05).
///
/// The system clock implements it in an outer layer; tests use a fake.
abstract interface class IClock {
  /// The current time, in UTC.
  DateTime get now;
}
