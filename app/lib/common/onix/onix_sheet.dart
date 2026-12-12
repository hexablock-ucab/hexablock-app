import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../theme/hexablock_theme.dart';
import '../../theme/onix_motion.dart';
import '../../theme/onix_type.dart';
import 'onix_route.dart';

/// The box of an Ónix sheet (spec §2.4): 8 from the sides and the bottom,
/// radius 28, padding 22/18/16, a vertical gradient `surface-2` →
/// `sheet-bottom` and a 1 px `line-strong` border; it scrolls when taller
/// than the screen minus 24.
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
      padding: EdgeInsets.fromLTRB(8, 0, 8, 8 + media.viewPadding.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight:
              media.size.height -
              24 -
              media.viewPadding.top -
              media.viewPadding.bottom,
        ),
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
/// veil fades in over a blur of 8 and the sheet rises 24 px while it fades
/// in (spec §6.5); with reduced motion it only fades (§8 `ui.hoja`). An
/// [opaque] veil (Fit's pause and how-to-play) blurs 20 and hides the board
/// (FIT-6).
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
    final blur = (opaque ? 20.0 : 8.0) * a;
    final rise = MediaQuery.disableAnimationsOf(context) ? 0.0 : 24.0;
    return Stack(
      fit: StackFit.expand,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onVeilTap,
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: blur, sigmaY: blur),
            child: ColoredBox(color: veil.withValues(alpha: veil.a * a)),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Transform.translate(
            offset: Offset(0, rise * (1 - a)),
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
}) => Navigator.of(context).push(
  _OnixSheetRoute<T>(
    builder: builder,
    opaqueVeil: opaque,
    dismissible: dismissible,
  ),
);

class _OnixSheetRoute<T> extends PopupRoute<T> with OwnTimes<T> {
  _OnixSheetRoute({
    required this.builder,
    required this.opaqueVeil,
    required this.dismissible,
  });

  final WidgetBuilder builder;
  final bool opaqueVeil;
  final bool dismissible;

  @override
  Color? get barrierColor => null;

  // The veil of the frame takes the taps, so the route has no barrier.
  @override
  bool get barrierDismissible => false;

  @override
  String? get barrierLabel => null;

  @override
  Duration get transitionDuration => OnixMotion.sheetIn;

  @override
  Duration get reverseTransitionDuration => OnixMotion.sheetOut;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final open = CurvedAnimation(
      parent: animation,
      curve: OnixMotion.easeOutCubic,
      reverseCurve: OnixMotion.easeInCubic,
    );
    return AnimatedBuilder(
      animation: open,
      builder: (context, child) => OnixSheetFrame(
        open: open.value,
        opaque: opaqueVeil,
        onVeilTap: dismissible ? () => Navigator.of(context).maybePop() : null,
        sheet: child!,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: OnixSheetBox(child: Builder(builder: builder)),
      ),
    );
  }
}

/// The title of a sheet and, under it, its [lead] in `text-muted`.
class OnixSheetHeading extends StatelessWidget {
  /// The heading with [title] and an optional [lead].
  const OnixSheetHeading(this.title, {this.lead = '', super.key});

  /// The title.
  final String title;

  /// The sentence under it; empty for none.
  final String lead;

  @override
  Widget build(BuildContext context) {
    final colors = DesignColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          style: OnixType.sheetTitle.copyWith(color: colors.color('text')),
        ),
        const SizedBox(height: 4),
        if (lead.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              lead,
              style: OnixType.body.copyWith(color: colors.color('text-muted')),
            ),
          ),
      ],
    );
  }
}

/// The buttons at the foot of a sheet (the prototype's `.acts`): 16 from
/// what is above and 8 between them; a row of two shares the width.
class OnixSheetActions extends StatelessWidget {
  /// The buttons, one line per entry of [rows].
  const OnixSheetActions(this.rows, {super.key});

  /// The lines of buttons, top to bottom.
  final List<List<Widget>> rows;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        for (final row in rows)
          Row(
            spacing: 8,
            children: [for (final button in row) Expanded(child: button)],
          ),
      ],
    ),
  );
}
