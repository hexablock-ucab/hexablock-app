import 'package:material_ui/material_ui.dart';

import '../../theme/onix_motion.dart';
import 'onix_number.dart';

/// A number of the HUD that counts up to its new [value] in [time] while it
/// gives a small jump (spec §7.2, the prototype's `roll` and `punch`); it
/// shows the value at once when it goes down or with reduced motion.
class RollingFigure extends StatefulWidget {
  /// The number [value] in [style].
  const RollingFigure(
    this.value, {
    required this.style,
    this.time = OnixMotion.roll,
    super.key,
  });

  /// The number to show.
  final int value;

  /// How it is written.
  final TextStyle style;

  /// How long it counts.
  final Duration time;

  @override
  State<RollingFigure> createState() => _RollingFigureState();
}

class _RollingFigureState extends State<RollingFigure>
    with SingleTickerProviderStateMixin {
  late final AnimationController _roll = AnimationController(
    vsync: this,
    value: 1,
  );
  late int _from = widget.value;

  int get _shown =>
      (_from +
              (widget.value - _from) *
                  OnixMotion.easeOutCubic.transform(_roll.value))
          .round();

  @override
  void didUpdateWidget(RollingFigure old) {
    super.didUpdateWidget(old);
    if (widget.value == old.value) {
      return;
    }
    if (widget.value < old.value || MediaQuery.disableAnimationsOf(context)) {
      _from = widget.value;
      _roll.value = 1;
      return;
    }
    final shown =
        (_from +
                (old.value - _from) *
                    OnixMotion.easeOutCubic.transform(_roll.value))
            .round();
    _from = shown;
    _roll
      ..duration = widget.time
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _roll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Punch(
    trigger: widget.value,
    child: AnimatedBuilder(
      animation: _roll,
      builder: (context, _) => Text(
        onixNumber(_shown),
        maxLines: 1,
        overflow: TextOverflow.clip,
        softWrap: false,
        style: widget.style,
      ),
    ),
  );
}

/// Makes [child] jump to [peak] of its size and back when [trigger] goes up
/// ([onFall] false) or down ([onFall] true).
class Punch extends StatefulWidget {
  /// The jump of a figure of the HUD: 1.12 in 220 ms, from its left.
  const Punch({required this.trigger, required this.child, super.key})
    : peak = 1.12,
      time = OnixMotion.punch,
      curve = OnixMotion.easeOutBack,
      alignment = const Alignment(-1, .4),
      onFall = false;

  /// The dip of a star of the HUD that is lost: .8 in 240 ms.
  const Punch.lost({required this.trigger, required this.child, super.key})
    : peak = .8,
      time = OnixMotion.hudStar,
      curve = OnixMotion.easeOutCubic,
      alignment = Alignment.center,
      onFall = true;

  /// The number whose change starts it.
  final int trigger;

  /// What jumps.
  final Widget child;

  /// The scale halfway.
  final double peak;

  /// How long it takes.
  final Duration time;

  /// The curve of the whole jump.
  final Curve curve;

  /// The point that stays still.
  final Alignment alignment;

  /// Whether it answers a fall of [trigger] instead of a rise.
  final bool onFall;

  @override
  State<Punch> createState() => _PunchState();
}

class _PunchState extends State<Punch> with SingleTickerProviderStateMixin {
  late final AnimationController _jump = AnimationController(
    vsync: this,
    duration: widget.time,
    value: 1,
  );

  @override
  void didUpdateWidget(Punch old) {
    super.didUpdateWidget(old);
    final moved = widget.onFall
        ? widget.trigger < old.trigger
        : widget.trigger > old.trigger;
    if (moved && !MediaQuery.disableAnimationsOf(context)) {
      _jump.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _jump.dispose();
    super.dispose();
  }

  // There and back, half of the way each; the curve may pass the end.
  double get _scale {
    final e = widget.curve.transform(_jump.value);
    final way = widget.peak - 1;
    return e < .5 ? 1 + way * 2 * e : widget.peak - way * 2 * (e - .5);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _jump,
    child: widget.child,
    builder: (context, child) => Transform.scale(
      scale: _scale,
      alignment: widget.alignment,
      child: child,
    ),
  );
}
