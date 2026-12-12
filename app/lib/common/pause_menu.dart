import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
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

/// Shows the pause menu; it knows no game, so every game screen uses it.
Future<PauseChoice> showPauseMenu(BuildContext context) async {
  final strings = AppStrings.of(context);
  final picked = await showDialog<PauseChoice>(
    context: context,
    builder: (context) => SimpleDialog(
      key: ScreenKeys.pauseMenu,
      title: Text(strings.text('pauseTitle')),
      children: [
        for (final (choice, key) in const [
          (PauseChoice.resume, 'pauseResume'),
          (PauseChoice.restart, 'pauseRestart'),
          (PauseChoice.howToPlay, 'pauseHowToPlay'),
          (PauseChoice.settings, 'actionSettings'),
          (PauseChoice.quit, 'pauseQuit'),
        ])
          SimpleDialogOption(
            key: switch (choice) {
              PauseChoice.resume => ScreenKeys.pauseResume,
              PauseChoice.restart => ScreenKeys.pauseRestart,
              PauseChoice.quit => ScreenKeys.pauseQuit,
              PauseChoice.howToPlay => ScreenKeys.pauseHowToPlay,
              _ => null,
            },
            onPressed: () => Navigator.of(context).pop(choice),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(strings.text(key)),
            ),
          ),
      ],
    ),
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
