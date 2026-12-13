import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

/// The time the player sees: what passes while the app is out of sight does
/// not count.
///
/// The clock of the frames goes on while the app is hidden, so the first
/// frame after it comes back would end every animation and give all that was
/// left of it, with its sounds, at once.
class SeenTime with WidgetsBindingObserver {
  int _absences = 0;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.hidden ||
        state == AppLifecycleState.paused) {
      _absences++;
    }
  }

  /// [onTick] with the seen time of a ticker in place of all of it.
  TickerCallback of(TickerCallback onTick) {
    var absences = _absences;
    var last = Duration.zero;
    var unseen = Duration.zero;
    return (elapsed) {
      if (elapsed < last) {
        // The ticker started again.
        last = Duration.zero;
        unseen = Duration.zero;
      }
      if (absences != _absences) {
        absences = _absences;
        unseen += elapsed - last;
      }
      last = elapsed;
      onTick(elapsed - unseen);
    };
  }
}

/// Tickers that count only the [SeenTime], for a screen whose animations go
/// on where they were when the player comes back.
mixin SeenTimeTickers<T extends StatefulWidget> on State<T>, TickerProvider {
  final SeenTime _seen = SeenTime();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(_seen);
  }

  @override
  Ticker createTicker(TickerCallback onTick) =>
      super.createTicker(_seen.of(onTick));

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(_seen);
    super.dispose();
  }
}
