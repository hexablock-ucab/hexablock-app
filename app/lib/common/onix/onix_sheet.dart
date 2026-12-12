import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../theme/hexablock_theme.dart';
import '../../theme/onix_motion.dart';

/// The box of an Ónix sheet (spec §2.4): 8 from the sides and the bottom,
/// radius 28, padding 22/18/16, a vertical gradient `#1A1C20` → `#121316`
/// and a 1 px `line-strong` border; it scrolls when taller than the screen
/// minus 24.
class OnixSheetBox extends StatelessWidget {
  /// The sheet around [child].
  const OnixSheetBox({required this.child, super.key});

  /// The content.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(8, 0, 8, 8 + media.padding.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight:
              media.size.height - 24 - media.padding.top - media.padding.bottom,
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1A1C20), Color(0xFF121316)],
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: colors.color('line-strong')),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 16),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// The veil and the rise of a sheet at [open] (0 to 1, already eased): the
/// veil fades in and the sheet rises 24 px while it fades in (spec §6.5).
/// An [opaque] veil (Fit's pause and how-to-play) blurs 20 and hides the
/// board (FIT-6).
class OnixSheetFrame extends StatelessWidget {
  /// The frame of [sheet] at [open].
  const OnixSheetFrame({
    required this.open,
    required this.sheet,
    this.opaque = false,
    this.onVeilTap,
    super.key,
  });

  /// How far the sheet has opened.
  final double open;

  /// The sheet.
  final Widget sheet;

  /// Whether the veil hides the board.
  final bool opaque;

  /// What a tap on the veil does; null keeps the sheet open.
  final VoidCallback? onVeilTap;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    final veil = colors.color(opaque ? 'scrim-opaque' : 'scrim');
    final a = open.clamp(0.0, 1.0);
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onVeilTap,
          child: opaque
              ? BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 20 * a, sigmaY: 20 * a),
                  child: ColoredBox(color: veil.withValues(alpha: veil.a * a)),
                )
              : ColoredBox(color: veil.withValues(alpha: veil.a * a)),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Transform.translate(
            offset: Offset(0, 24 * (1 - a)),
            child: Opacity(opacity: a, child: sheet),
          ),
        ),
      ],
    );
  }
}

/// Shows [builder]'s content in an Ónix sheet over the screen (spec §6.5):
/// it opens in 280 ms easeOutCubic and closes in 180 ms easeInCubic; a tap
/// on the veil closes it when [dismissible].
Future<T?> showOnixSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool opaque = false,
  bool dismissible = true,
}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: false,
  barrierColor: const Color(0x00000000),
  transitionDuration: OnixMotion.sheetIn,
  pageBuilder: (context, _, _) => const SizedBox.shrink(),
  transitionBuilder: (context, animation, _, _) {
    final open = CurvedAnimation(
      parent: animation,
      curve: OnixMotion.easeOutCubic,
      reverseCurve: OnixMotion.easeInCubic,
    );
    return AnimatedBuilder(
      animation: open,
      builder: (context, _) => OnixSheetFrame(
        open: open.value,
        opaque: opaque,
        onVeilTap: dismissible ? () => Navigator.of(context).maybePop() : null,
        sheet: Material(
          type: MaterialType.transparency,
          child: OnixSheetBox(child: Builder(builder: builder)),
        ),
      ),
    );
  },
);
