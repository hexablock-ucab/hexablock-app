import 'package:material_ui/material_ui.dart';

import '../../theme/hexablock_theme.dart';
import '../../theme/onix_motion.dart';
import '../../theme/onix_type.dart';
import '../touch_feedback.dart';
import 'onix_icons.dart';

/// One option of a segmented selector.
typedef Segment<T> = ({T value, String label, List<String> icon, Key? key});

/// The selector of a few options (spec §6.7): 48 high, radius 14, a thumb of
/// radius 11 that slides under the chosen one in 200 ms.
class SegmentedSelector<T> extends StatelessWidget {
  /// The selector of [segments] with [selected] chosen.
  const SegmentedSelector({
    required this.segments,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  /// The options, left to right.
  final List<Segment<T>> segments;

  /// The chosen value.
  final T selected;

  /// Called with another value.
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final index = segments.indexWhere((s) => s.value == selected);
    final count = segments.length;
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: colors.color('field'),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.color('line')),
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: OnixMotion.segment,
            curve: OnixMotion.easeOutCubic,
            alignment: Alignment(
              count < 2 ? 0 : -1 + 2 * index / (count - 1),
              0,
            ),
            child: FractionallySizedBox(
              widthFactor: 1 / count,
              heightFactor: 1,
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.color('seg-thumb'),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: colors.color('line')),
                  ),
                ),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final segment in segments)
                Expanded(child: _option(context, segment)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _option(BuildContext context, Segment<T> segment) {
    final colors = DesignColors.of(context);
    final on = segment.value == selected;
    final color = colors.color(on ? 'text' : 'text-muted');
    final press = context.tapped(() => onSelected(segment.value));
    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      checked: on,
      label: segment.label,
      excludeSemantics: true,
      onTap: press,
      child: GestureDetector(
        key: segment.key,
        behavior: HitTestBehavior.opaque,
        onTap: press,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 7,
          children: [
            if (segment.icon.isNotEmpty)
              StrokeIcon(segment.icon, size: 16, color: color),
            Flexible(
              child: Text(
                segment.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: OnixType.segment.copyWith(
                  color: color,
                  fontWeight: on ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
