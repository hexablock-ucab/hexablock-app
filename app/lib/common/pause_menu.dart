import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../theme/hexablock_theme.dart';
import '../theme/onix_type.dart';
import 'onix/onix_buttons.dart';
import 'onix/onix_sheet.dart';
import '../screen_keys.dart';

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
}) {
  final strings = AppStrings.of(context);
  return showDialog<ResumeChoice>(
    context: context,
    builder: (context) => AlertDialog(
      key: ScreenKeys.resumeDialog,
      title: Text(strings.text('resumeTitle')),
      content: Text(
        levelNumber == null
            ? strings.text('resumeBody', {'game': gameName})
            : strings.text('resumeLevelBody', {
                'game': gameName,
                'level': levelNumber,
              }),
      ),
      actions: [
        OutlinedButton(
          key: ScreenKeys.resumeNewGame,
          onPressed: () => Navigator.of(context).pop(ResumeChoice.newGame),
          child: Text(strings.text('resumeNewGame')),
        ),
        FilledButton(
          key: ScreenKeys.resumeContinue,
          onPressed: () =>
              Navigator.of(context).pop(ResumeChoice.continueSaved),
          child: Text(strings.text('resumeContinue')),
        ),
      ],
    ),
  );
}

/// Shows the pause menu in an Ónix sheet (spec §6.5); it knows no game, so
/// every game screen uses it. [subtitle] goes under «Pausa»; an [opaque]
/// veil hides the board (Fit, FIT-6).
Future<PauseChoice> showPauseMenu(
  BuildContext context, {
  String subtitle = '',
  bool opaque = false,
}) async {
  final strings = AppStrings.of(context);
  final picked = await showOnixSheet<PauseChoice>(
    context,
    opaque: opaque,
    builder: (context) {
      final colors = DesignColors.of(context);
      final pop = Navigator.of(context).pop;
      OnixButton option(PauseChoice choice, String key, {Key? id}) =>
          OnixButton(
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
          Text(strings.text('pauseTitle'), style: OnixType.sheetTitle),
          if (subtitle.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                subtitle,
                style: OnixType.body.copyWith(
                  color: colors.color('text-muted'),
                ),
              ),
            ),
          const SizedBox(height: 16),
          option(PauseChoice.resume, 'pauseResume', id: ScreenKeys.pauseResume),
          const SizedBox(height: 8),
          option(
            PauseChoice.howToPlay,
            'pauseHowToPlay',
            id: ScreenKeys.pauseHowToPlay,
          ),
          const SizedBox(height: 8),
          option(
            PauseChoice.restart,
            'pauseRestart',
            id: ScreenKeys.pauseRestart,
          ),
          const SizedBox(height: 8),
          option(PauseChoice.settings, 'actionSettings'),
          const SizedBox(height: 8),
          option(PauseChoice.quit, 'pauseQuit', id: ScreenKeys.pauseQuit),
        ],
      );
    },
  );
  return picked ?? PauseChoice.resume;
}

/// Asks before leaving a level (mockup 17): what is lost and what is kept.
/// Answers true when the player confirms.
Future<bool> showLeaveConfirmation(
  BuildContext context, {
  required int moves,
  required String time,
}) async {
  final strings = AppStrings.of(context);
  final leave = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      key: ScreenKeys.leaveConfirmation,
      title: Text(strings.text('leaveTitle')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.text('leaveLost', {'moves': moves, 'time': time})),
          const SizedBox(height: 8),
          Text(strings.text('leaveKept')),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(strings.text('pauseResume')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(strings.text('leaveConfirm')),
        ),
      ],
    ),
  );
  return leave ?? false;
}
