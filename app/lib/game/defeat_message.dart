import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../rendering/onix/onix_colors.dart';
import '../screen_keys.dart';
import '../theme/onix_type.dart';
import 'defeat_motion.dart';

/// Why a game is lost, as the keys of its title and reason. The composition
/// root gives one per game that can be lost.
typedef DefeatWords = ({String titleKey, String reasonKey});

/// The words over a lost board (spec §7.6), on a soft shadow cut to the plate
/// so that they read the same in both themes.
class DefeatMessage extends StatelessWidget {
  /// The [words] centred on [centre], inside [plate], at the moment of
  /// [progress] along [motion].
  const DefeatMessage({
    required this.words,
    required this.motion,
    required this.progress,
    required this.centre,
    required this.plate,
    super.key,
  });

  /// What it says.
  final DefeatWords words;

  /// The timeline of the loss.
  final DefeatMotion motion;

  /// The share of the timeline that has passed.
  final Animation<double> progress;

  /// The middle of the board.
  final Offset centre;

  /// The outline of the plate.
  final Path plate;

  static const double _rise = 8;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: progress,
        builder: (context, said) {
          final shown = motion.messageAt(motion.length * progress.value);
          if (shown <= 0) {
            return const SizedBox.shrink();
          }
          return Opacity(
            opacity: shown,
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(painter: _ShadePainter(centre, plate)),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: centre.dy + (motion.rises ? _rise * (1 - shown) : 0),
                  child: FractionalTranslation(
                    translation: const Offset(0, -.5),
                    child: said,
                  ),
                ),
              ],
            ),
          );
        },
        child: Semantics(
          key: ScreenKeys.defeatMessage,
          liveRegion: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  strings.text(words.titleKey),
                  textAlign: TextAlign.center,
                  style: OnixType.defeatTitle.copyWith(color: OnixColors.ivory),
                ),
                const SizedBox(height: 5),
                Text(
                  strings.text(words.reasonKey),
                  textAlign: TextAlign.center,
                  style: OnixType.body.copyWith(color: OnixColors.defeatReason),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// The soft ellipse under the words, inside the plate only.
class _ShadePainter extends CustomPainter {
  _ShadePainter(this.centre, this.plate);

  final Offset centre;
  final Path plate;

  static const double _halfHeight = 72;

  @override
  void paint(Canvas canvas, Size size) {
    const ink = Color(0xFF0C0D0F);
    final oval = Rect.fromCenter(
      center: centre,
      width: size.width * 1.24,
      height: _halfHeight * 2,
    );
    canvas
      ..save()
      ..clipPath(plate)
      ..translate(centre.dx, centre.dy)
      ..scale(oval.width / oval.height, 1)
      ..drawCircle(
        Offset.zero,
        _halfHeight,
        Paint()
          ..shader =
              RadialGradient(
                colors: [
                  ink.withValues(alpha: .92),
                  ink.withValues(alpha: .8),
                  ink.withValues(alpha: 0),
                ],
                stops: const [0, .55, 1],
              ).createShader(
                Rect.fromCircle(center: Offset.zero, radius: _halfHeight),
              ),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_ShadePainter old) =>
      old.centre != centre || old.plate != plate;
}
