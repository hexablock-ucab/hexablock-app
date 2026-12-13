import 'package:material_ui/material_ui.dart';

import '../../theme/hexablock_theme.dart';
import '../../theme/onix_type.dart';
import '../touch_feedback.dart';
import 'onix_icons.dart';
import 'onix_switch.dart';

/// The heading of a group of rows (spec §6.7).
class OnixGroupTitle extends StatelessWidget {
  /// The heading [text].
  const OnixGroupTitle(this.text, {super.key});

  /// What the group is.
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
    child: Semantics(
      header: true,
      child: Text(
        text,
        style: OnixType.groupTitle.copyWith(
          color: DesignColors.of(context).color('text-muted'),
        ),
      ),
    ),
  );
}

/// A card of rows (spec §6.7): radius 22, the gradient of the home cards and
/// a hairline between rows.
class OnixRowCard extends StatelessWidget {
  /// The card of [rows].
  const OnixRowCard(this.rows, {super.key});

  /// The rows, top to bottom.
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          // The gradient of the home cards.
          colors: dark
              ? const [Color(0xFF17191C), Color(0xFF0F1012)]
              : [colors.color('surface'), colors.color('sheet-bottom')],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.color('line')),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, row) in rows.indexed) ...[
              if (i > 0) Divider(height: 1, color: colors.color('line')),
              row,
            ],
          ],
        ),
      ),
    );
  }
}

/// A row of a card, at least 60 high: a [title] and its [subtitle], with
/// something at each side. With [onTap] it opens something and ends in a
/// chevron.
class OnixRow extends StatelessWidget {
  /// The row of [title].
  const OnixRow({
    required this.title,
    this.subtitle = '',
    this.leading,
    this.trailing,
    this.onTap,
    super.key,
  });

  /// The main text.
  final String title;

  /// What is under it; empty for nothing.
  final String subtitle;

  /// What is before the text.
  final Widget? leading;

  /// What is after the text.
  final Widget? trailing;

  /// What a tap opens.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final muted = colors.color('text-muted');
    final row = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          spacing: 12,
          children: [
            ?leading,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: OnixType.body.copyWith(color: colors.color('text')),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      style: OnixType.rowDetail.copyWith(color: muted),
                    ),
                ],
              ),
            ),
            ?trailing,
            if (onTap != null)
              StrokeIcon(OnixIcons.forward, size: 18, color: muted),
          ],
        ),
      ),
    );
    if (onTap == null) {
      return MergeSemantics(child: row);
    }
    final press = context.tapped(onTap);
    return Semantics(
      button: true,
      label: [title, subtitle].where((t) => t.isNotEmpty).join('. '),
      excludeSemantics: true,
      onTap: press,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: press,
        child: row,
      ),
    );
  }
}

/// A row with a switch; the whole row is touched.
class OnixSwitchRow extends StatelessWidget {
  /// The switch of [title], [value] on or off.
  const OnixSwitchRow({
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle = '',
    super.key,
  });

  /// What it switches.
  final String title;

  /// What is under it.
  final String subtitle;

  /// Whether it is on.
  final bool value;

  /// Called with the new value.
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    void flip() => context.switched(onChanged).call(!value);
    return Semantics(
      toggled: value,
      label: [title, subtitle].where((t) => t.isNotEmpty).join('. '),
      excludeSemantics: true,
      onTap: flip,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: flip,
        child: OnixRow(
          title: title,
          subtitle: subtitle,
          trailing: OnixSwitchTrack(value),
        ),
      ),
    );
  }
}
