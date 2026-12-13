import 'package:material_ui/material_ui.dart';

import '../../theme/hexablock_theme.dart';
import '../../theme/onix_motion.dart';
import '../../theme/onix_type.dart';
import '../touch_feedback.dart';
import 'onix_icons.dart';
import 'rolling_figure.dart';

/// An icon button of the Ónix interface (spec §2.4): 48 × 48, radius 14, a
/// 22 stroke icon in `primary-deep`; pressed, a white veil of 6 %; disabled,
/// opacity .32 and no touch. [label] is what screen readers say.
class OnixIconButton extends StatefulWidget {
  /// A button that runs [onPressed]; null disables it.
  const OnixIconButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.sounds = true,
    super.key,
  });

  /// Whether a tap sounds like a button; not when what it does has its own
  /// sound.
  final bool sounds;

  /// The icon.
  final Widget icon;

  /// The name screen readers say and the tooltip shows.
  final String label;

  /// What a tap does; null disables the button.
  final VoidCallback? onPressed;

  @override
  State<OnixIconButton> createState() => _OnixIconButtonState();
}

class _OnixIconButtonState extends State<OnixIconButton> {
  bool _pressed = false;

  void _press(bool pressed) {
    if (_pressed != pressed) {
      setState(() => _pressed = pressed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final enabled = widget.onPressed != null;
    final press = widget.sounds
        ? context.tapped(widget.onPressed)
        : widget.onPressed;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      excludeSemantics: true,
      onTap: press,
      child: Tooltip(
        message: widget.label,
        excludeFromSemantics: true,
        child: Opacity(
          opacity: enabled ? 1 : .32,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: enabled ? (_) => _press(true) : null,
            onTapUp: enabled ? (_) => _press(false) : null,
            onTapCancel: enabled ? () => _press(false) : null,
            onTap: press,
            child: Container(
              width: 48,
              height: 48,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: _pressed
                    ? const Color(0x0FFFFFFF)
                    : const Color(0x00FFFFFF),
              ),
              child: IconTheme(
                data: IconThemeData(
                  color: colors.color('primary-deep'),
                  size: 22,
                ),
                child: widget.icon,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The kinds of Ónix text button (spec §2.4).
enum OnixButtonKind {
  /// Ivory with dark text: the recommended action.
  primary,

  /// A 6 % white veil with a hairline border.
  secondary,
}

/// A text button of the Ónix interface (spec §2.4): 48 high, radius 14,
/// 16/600 text (14 when [small]); pressed, it scales to .98 in 120 ms.
class OnixButton extends StatefulWidget {
  /// A button of [kind] that shows [label] and runs [onPressed].
  const OnixButton({
    required this.label,
    required this.onPressed,
    this.kind = OnixButtonKind.primary,
    this.small = false,
    this.expand = true,
    this.busy = false,
    super.key,
  });

  /// The text.
  final String label;

  /// What a tap does; null disables the button.
  final VoidCallback? onPressed;

  /// Primary or secondary.
  final OnixButtonKind kind;

  /// Whether the text is 14 with 14 of side padding.
  final bool small;

  /// Whether what it does is running: it shows a spinner instead of the
  /// text and takes no taps.
  final bool busy;

  /// Whether the button takes the whole width it gets.
  final bool expand;

  @override
  State<OnixButton> createState() => _OnixButtonState();
}

class _OnixButtonState extends State<OnixButton> {
  bool _pressed = false;

  void _press(bool pressed) {
    if (_pressed != pressed) {
      setState(() => _pressed = pressed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final enabled = widget.onPressed != null && !widget.busy;
    final primary = widget.kind == OnixButtonKind.primary;
    final style = (widget.small ? OnixType.smallButton : OnixType.button)
        .copyWith(
          color: primary
              ? colors.color('text-on-accent')
              : colors.color('text'),
        );
    final button = Container(
      constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
      padding: EdgeInsets.symmetric(horizontal: widget.small ? 14 : 18),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.color(primary ? 'primary' : 'fill'),
        borderRadius: BorderRadius.circular(14),
        border: primary ? null : Border.all(color: colors.color('line')),
      ),
      child: widget.busy
          ? SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: style.color,
                semanticsLabel: widget.label,
              ),
            )
          : Text(widget.label, style: style, textAlign: TextAlign.center),
    );
    return Semantics(
      button: true,
      enabled: enabled,
      child: Opacity(
        opacity: enabled || widget.busy ? 1 : .32,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: enabled ? (_) => _press(true) : null,
          onTapUp: enabled ? (_) => _press(false) : null,
          onTapCancel: enabled ? () => _press(false) : null,
          onTap: context.tapped(enabled ? widget.onPressed : null),
          child: AnimatedScale(
            scale: _pressed ? .98 : 1,
            duration: OnixMotion.buttonPress,
            curve: OnixMotion.easeOutCubic,
            child: widget.expand
                ? SizedBox(width: double.infinity, child: button)
                : button,
          ),
        ),
      ),
    );
  }
}

/// A gold chip (spec §2.4): 12 gold text, a 1 px `chip-border`, pill radius,
/// padding 3/9.
class OnixChip extends StatelessWidget {
  /// A chip that says [label]; [quiet] writes it in gray, for what is not
  /// an achievement.
  const OnixChip(this.label, {this.quiet = false, super.key});

  /// Whether the chip is gray.
  final bool quiet;

  /// The text.
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 9),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: colors.color(quiet ? 'line-strong' : 'chip-border'),
        ),
      ),
      child: Text(
        label,
        maxLines: 1,
        style: OnixType.label.copyWith(
          color: colors.color(quiet ? 'text-muted' : 'primary-text'),
        ),
      ),
    );
  }
}

/// Three stars that say how many are earned or still in play: earned ones
/// filled in gold, lost ones outlined in `text-disabled` (NFR-07c).
class OnixStars extends StatelessWidget {
  /// [earned] of 3 stars, each [size] wide with [gap] between.
  const OnixStars(this.earned, {this.size = 17, this.gap = 4, super.key});

  /// How many are filled.
  final int earned;

  /// The side of one star.
  final double size;

  /// The space between stars.
  final double gap;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final gold = colors.color('star');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) SizedBox(width: gap),
          Punch.lost(
            trigger: i < earned ? 1 : 0,
            child: StrokeIcon(
              OnixIcons.star,
              size: size,
              strokeWidth: 1.4,
              color: i < earned ? gold : colors.color('text-disabled'),
              fill: i < earned ? gold : null,
            ),
          ),
        ],
      ],
    );
  }
}
