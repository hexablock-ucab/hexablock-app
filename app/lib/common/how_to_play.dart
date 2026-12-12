import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_type.dart';
import 'onix/onix_buttons.dart';
import 'onix/onix_sheet.dart';

/// What the how-to-play modal of one game says (FR-17, mockups 19 to 19d):
/// its name, its steps, the stars rule when the game shows one (an empty
/// [starsKey] means none) and whether the modal stops a clock.
typedef HowToPlay = ({
  String gameId,
  String nameKey,
  List<String> stepKeys,
  String starsKey,
  bool stopsClock,
});

/// Shows how to play [howTo]; it knows no game, so every screen uses it.
Future<void> showHowToPlay(BuildContext context, HowToPlay howTo) =>
    showOnixSheet<void>(
      context,
      opaque: howTo.stopsClock,
      builder: (context) => _HowToPlayDialog(howTo),
    );

class _HowToPlayDialog extends StatelessWidget {
  const _HowToPlayDialog(this.howTo);

  final HowToPlay howTo;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final colors = DesignColors.of(context);
    final accent = colors.gameColor(howTo.gameId);
    final heading = OnixType.label.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: colors.color('text-muted'),
    );
    final text = OnixType.body.copyWith(
      fontSize: 15,
      color: colors.color('primary-deep'),
    );
    // The content of the how-to-play sheet (spec §6.5): title, the game,
    // one section per step (13/600 `text-muted` heading, 15 `primary-deep`
    // text) and «Entendido».
    return Column(
      key: ScreenKeys.howToPlay,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            Text(strings.text('howToPlayTitle'), style: OnixType.sheetTitle),
            if (howTo.stopsClock)
              OnixChip(
                strings.text('howToPlayClockPaused'),
                key: ScreenKeys.howToPlayClock,
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(strings.text(howTo.nameKey), style: text.copyWith(color: accent)),
        for (var i = 0; i < howTo.stepKeys.length; i++) ...[
          const SizedBox(height: 14),
          Text('${i + 1}', style: heading),
          const SizedBox(height: 4),
          Text(strings.text(howTo.stepKeys[i]), style: text),
        ],
        if (howTo.starsKey.isNotEmpty) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              const OnixStars(3),
              const SizedBox(width: 12),
              Expanded(child: Text(strings.text(howTo.starsKey), style: text)),
            ],
          ),
        ],
        const SizedBox(height: 16),
        OnixButton(
          key: ScreenKeys.howToPlayGotIt,
          label: strings.text('howToPlayGotIt'),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}

/// The app-bar button that opens how to play [howTo].
class HowToPlayButton extends StatelessWidget {
  /// A button for [howTo].
  const HowToPlayButton(this.howTo, {super.key});

  /// What the modal says.
  final HowToPlay howTo;

  @override
  Widget build(BuildContext context) => IconButton(
    key: ScreenKeys.howToPlayButton,
    tooltip: AppStrings.of(context).text('howToPlayTitle'),
    onPressed: () => showHowToPlay(context, howTo),
    icon: const Icon(Icons.help_outline),
  );
}
