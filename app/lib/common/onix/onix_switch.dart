import 'package:material_ui/material_ui.dart';

import '../../theme/hexablock_theme.dart';
import '../../theme/onix_motion.dart';
import '../../theme/onix_type.dart';
import '../touch_feedback.dart';
import 'onix_icons.dart';

/// A line of a sheet (the prototype's `.tog`): at least 48 high, a hairline
/// above, [label] at the left and [trailing] at the right; the whole line
/// is touched.
class _SheetLine extends StatelessWidget {
  const _SheetLine({
    required this.label,
    required this.trailing,
    required this.onTap,
  });

  final String label;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: colors.color('line'))),
        ),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Text(
                label,
                style: OnixType.body.copyWith(color: colors.color('text')),
              ),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}

/// A switch with its label in a sheet (spec §2.4): 46 × 28, its 22 knob
/// slides 18 in 180 ms easeOutCubic over a track that turns gold.
class OnixSwitchLine extends StatelessWidget {
  /// The switch of [label], [value] on or off.
  const OnixSwitchLine({
    required this.label,
    required this.value,
    required this.onChanged,
    super.key,
  });

  /// What it switches.
  final String label;

  /// Whether it is on.
  final bool value;

  /// Called with the new value.
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: value,
    label: label,
    excludeSemantics: true,
    onTap: () => context.switched(onChanged)(!value),
    child: _SheetLine(
      label: label,
      trailing: OnixSwitchTrack(value),
      onTap: () => context.switched(onChanged)(!value),
    ),
  );
}

/// The track and knob of a switch (spec §2.4): 46 × 28, the 22 knob slides
/// 18 in 180 ms easeOutCubic over a track that turns gold.
class OnixSwitchTrack extends StatelessWidget {
  /// The track, [on] or off.
  const OnixSwitchTrack(this.on, {super.key});

  /// Whether it is on.
  final bool on;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final off = dark ? const Color(0x24FFFFFF) : const Color(0x24000000);
    final knobOff = dark ? const Color(0xFFCFCCC5) : colors.color('surface-2');
    final knobOn = dark ? const Color(0xFF15161A) : colors.color('surface-2');
    return AnimatedContainer(
      duration: OnixMotion.toggle,
      width: 46,
      height: 28,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: on ? colors.color('star') : off,
        borderRadius: BorderRadius.circular(14),
      ),
      child: AnimatedAlign(
        duration: OnixMotion.toggle,
        curve: OnixMotion.easeOutCubic,
        alignment: on ? Alignment.centerRight : Alignment.centerLeft,
        child: AnimatedContainer(
          duration: OnixMotion.toggle,
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: on ? knobOn : knobOff,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

/// A line of a sheet that opens another screen, like the settings from the
/// pause.
class OnixLinkLine extends StatelessWidget {
  /// The line of [label] that runs [onTap].
  const OnixLinkLine({required this.label, required this.onTap, super.key});

  /// What it opens.
  final String label;

  /// Opens it.
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: context.tapped(onTap),
    child: _SheetLine(
      label: label,
      trailing: StrokeIcon(
        OnixIcons.forward,
        size: 20,
        color: DesignColors.of(context).color('text-muted'),
      ),
      onTap: context.tapped(onTap)!,
    ),
  );
}
