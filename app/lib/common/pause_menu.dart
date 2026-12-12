import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../screen_keys.dart';
import 'onix/onix_buttons.dart';
import 'onix/onix_sheet.dart';
import 'onix/onix_switch.dart';
import 'settings_builder.dart';

/// What the player picks in the pause menu (CU-03, mockup 16).
enum PauseChoice { resume, restart, howToPlay, settings, quit }

/// What the player picks when opening a variant that has a saved game (FR-16).
enum ResumeChoice { continueSaved, newGame }

/// Offers "Continue" or "New game" when entering a variant with a saved game
/// (FR-16). Answers null when dismissed without picking.
Future<ResumeChoice?> showResumeOrNewDialog(
  BuildContext context, {
  required String gameName,
  int? levelNumber,
}) => showOnixSheet<ResumeChoice>(
  context,
  builder: (context) {
    final strings = AppStrings.of(context);
    final pop = Navigator.of(context).pop<ResumeChoice>;
    return Column(
      key: ScreenKeys.resumeDialog,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OnixSheetHeading(
          strings.text('resumeTitle'),
          lead: levelNumber == null
              ? strings.text('resumeBody', {'game': gameName})
              : strings.text('resumeLevelBody', {
                  'game': gameName,
                  'level': levelNumber,
                }),
        ),
        OnixSheetActions([
          [
            OnixButton(
              key: ScreenKeys.resumeContinue,
              label: strings.text('resumeContinue'),
              onPressed: () => pop(ResumeChoice.continueSaved),
            ),
          ],
          [
            OnixButton(
              key: ScreenKeys.resumeNewGame,
              label: strings.text('resumeNewGame'),
              kind: OnixButtonKind.secondary,
              onPressed: () => pop(ResumeChoice.newGame),
            ),
          ],
        ]),
      ],
    );
  },
);

/// Shows the pause menu in an Ónix sheet (spec §6.5); it knows no game, so
/// every game screen uses it. [subtitle] goes under «Pausa»; an [opaque]
/// veil hides the board (Fit, FIT-6). With [settings] it has the switches of
/// the music, the effects and the vibration. [quitKey] names where leaving
/// goes.
Future<PauseChoice> showPauseMenu(
  BuildContext context, {
  String subtitle = '',
  bool opaque = false,
  String quitKey = 'pauseQuit',
  SettingsViewModel? settings,
}) async {
  final picked = await showOnixSheet<PauseChoice>(
    context,
    opaque: opaque,
    builder: (context) {
      final strings = AppStrings.of(context);
      final pop = Navigator.of(context).pop<PauseChoice>;
      OnixButton option(PauseChoice choice, String key, Key id) => OnixButton(
        key: id,
        label: strings.text(key),
        kind: choice == PauseChoice.resume
            ? OnixButtonKind.primary
            : OnixButtonKind.secondary,
        onPressed: () => pop(choice),
      );
      return Column(
        key: ScreenKeys.pauseMenu,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OnixSheetHeading(strings.text('pauseTitle'), lead: subtitle),
          OnixSheetActions([
            [option(PauseChoice.resume, 'pauseResume', ScreenKeys.pauseResume)],
            [
              option(
                PauseChoice.howToPlay,
                'pauseHowToPlay',
                ScreenKeys.pauseHowToPlay,
              ),
              option(
                PauseChoice.restart,
                'pauseRestart',
                ScreenKeys.pauseRestart,
              ),
            ],
            [option(PauseChoice.quit, quitKey, ScreenKeys.pauseQuit)],
          ]),
          const SizedBox(height: 14),
          if (settings != null) _Switches(settings),
          OnixLinkLine(
            key: ScreenKeys.pauseSettings,
            label: strings.text('actionSettings'),
            onTap: () => pop(PauseChoice.settings),
          ),
        ],
      );
    },
  );
  return picked ?? PauseChoice.resume;
}

/// The switches of the pause: music, effects and vibration (spec §6.5).
class _Switches extends StatelessWidget {
  const _Switches(this.settings);

  final SettingsViewModel settings;

  @override
  Widget build(BuildContext context) => SettingsBuilder(
    settings: settings,
    builder: (context, preferences) {
      final strings = AppStrings.of(context);
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          OnixSwitchLine(
            key: ScreenKeys.musicSwitch,
            label: strings.text('settingsMusic'),
            value: preferences.musicOn,
            onChanged: settings.changeMusic,
          ),
          OnixSwitchLine(
            key: ScreenKeys.effectsSwitch,
            label: strings.text('settingsEffects'),
            value: preferences.effectsOn,
            onChanged: settings.changeEffects,
          ),
          OnixSwitchLine(
            key: ScreenKeys.hapticsSwitch,
            label: strings.text('settingsHaptics'),
            value: preferences.hapticsOn,
            onChanged: settings.changeHaptics,
          ),
        ],
      );
    },
  );
}
