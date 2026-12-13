import 'package:material_ui/material_ui.dart';

import '../../theme/hexablock_theme.dart';
import '../../theme/onix_motion.dart';
import '../../theme/onix_type.dart';

/// The sheet fixed at the foot of a secondary screen with what the player can
/// do now (spec §6.7): 8 from the sides and the bottom, radius 28. When
/// [content] changes, the new one fades in and rises 6 px.
class AnchoredSheet extends StatelessWidget {
  /// The sheet around [child]; [content] names what it shows.
  const AnchoredSheet({required this.content, required this.child, super.key});

  /// What the sheet is about; a new value plays the swap.
  final Object content;

  /// The content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final rise = MediaQuery.disableAnimationsOf(context)
        ? 0.0
        : OnixMotion.dockRise;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Semantics(
        container: true,
        liveRegion: true,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [colors.color('surface-2'), colors.color('sheet-bottom')],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: colors.color('line-strong')),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
            child: TweenAnimationBuilder<double>(
              key: ValueKey<Object>(content),
              tween: Tween(begin: 0, end: 1),
              duration: OnixMotion.dockSwap,
              curve: OnixMotion.easeOutCubic,
              builder: (context, t, child) => Opacity(
                opacity: t,
                child: Transform.translate(
                  offset: Offset(0, rise * (1 - t)),
                  child: child,
                ),
              ),
              child: SizedBox(width: double.infinity, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

/// The title of an anchored sheet (20/600).
class AnchoredSheetTitle extends StatelessWidget {
  /// The title [text].
  const AnchoredSheetTitle(this.text, {super.key});

  /// The text.
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: OnixType.dockTitle.copyWith(
      color: DesignColors.of(context).color('text'),
    ),
  );
}
