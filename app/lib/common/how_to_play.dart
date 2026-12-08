import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import '../theme/hexablock_theme.dart';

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
    showDialog<void>(
      context: context,
      builder: (context) => _HowToPlayDialog(howTo),
    );

class _HowToPlayDialog extends StatelessWidget {
  const _HowToPlayDialog(this.howTo);

  final HowToPlay howTo;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final accent = DesignColors.of(context).gameColor(howTo.gameId);
    return Dialog(
      key: ScreenKeys.howToPlay,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text(
                  strings.text('howToPlayTitle'),
                  style: theme.textTheme.headlineSmall,
                ),
                if (howTo.stopsClock)
                  Chip(
                    key: ScreenKeys.howToPlayClock,
                    avatar: const Icon(Icons.pause, size: 18),
                    label: Text(strings.text('howToPlayClockPaused')),
                  ),
              ],
            ),
            Text(
              strings.text(howTo.nameKey),
              style: theme.textTheme.titleLarge?.copyWith(color: accent),
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < howTo.stepKeys.length; i++)
              Card(
                color: colors.surfaceContainerHigh,
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: accent,
                        foregroundColor: colors.surface,
                        child: Text('${i + 1}'),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          strings.text(howTo.stepKeys[i]),
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (howTo.starsKey.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  children: [
                    for (var i = 0; i < 3; i++)
                      Icon(Icons.star, color: colors.tertiary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        strings.text(howTo.starsKey),
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            FilledButton(
              key: ScreenKeys.howToPlayGotIt,
              onPressed: () => Navigator.of(context).pop(),
              child: Text(strings.text('howToPlayGotIt')),
            ),
          ],
        ),
      ),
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
