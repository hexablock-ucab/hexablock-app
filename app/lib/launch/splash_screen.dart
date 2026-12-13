import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../common/onix/hexa_logo.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_motion.dart';
import '../theme/onix_type.dart';
import 'splash_mark.dart';
import 'splash_motion.dart';

/// The loading screen (spec §6.8): it stays at least its sequence and until
/// [ready] ends.
class SplashScreen extends StatefulWidget {
  /// The loading screen of an app that is [ready] when that ends.
  const SplashScreen({
    required this.ready,
    required this.onSnap,
    required this.onDone,
    super.key,
  });

  /// What the app is loading.
  final Future<void> ready;

  /// The bar lands.
  final VoidCallback onSnap;

  /// The home screen may take over.
  final VoidCallback onDone;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tick);
  Duration _elapsed = Duration.zero;
  bool _ready = false;
  bool _snapped = false;

  @override
  void initState() {
    super.initState();
    unawaited(widget.ready.whenComplete(() => _ready = true));
    unawaited(_ticker.start());
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _tick(Duration elapsed) {
    if (!_snapped && elapsed >= OnixMotion.splashSnap) {
      _snapped = true;
      widget.onSnap();
    }
    setState(() => _elapsed = elapsed);
    if (const SplashMotion().isOver(elapsed, ready: _ready)) {
      _ticker.stop();
      widget.onDone();
    }
  }

  @override
  Widget build(BuildContext context) {
    final motion = SplashMotion(
      reduced: MediaQuery.disableAnimationsOf(context),
    );
    final colors = DesignColors.of(context);
    return Material(
      key: ScreenKeys.splash,
      color: colors.color('bg'),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The plate stays in the middle of the screen, as in the launch
          // image of the platform.
          CustomPaint(
            size: SplashMarkPainter.room,
            painter: SplashMarkPainter(
              left: motion.leftAt(_elapsed),
              right: motion.rightAt(_elapsed),
              bar: motion.barAt(_elapsed),
              sheen: motion.sheenAt(_elapsed),
            ),
          ),
          Align(
            alignment: Alignment.center,
            child: Transform.translate(
              offset: const Offset(0, 138),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Opacity(
                    opacity: motion.nameAt(_elapsed).clamp(0, 1),
                    child: HexaWordmark(
                      color: colors.color('text'),
                      muted: colors.color('text-muted'),
                      style: OnixType.brand,
                    ),
                  ),
                  const SizedBox(height: 22),
                  Opacity(
                    opacity: motion.waits(_elapsed, ready: _ready) ? 1 : 0,
                    child: SizedBox(
                      width: 72,
                      child: Row(
                        spacing: 3,
                        children: [
                          for (var i = 0; i < 3; i++)
                            Expanded(
                              child: Container(
                                height: 3,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(2),
                                  color: Color.lerp(
                                    colors.color('line-strong'),
                                    colors.color('gold'),
                                    motion.segmentAt(_elapsed, i),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
