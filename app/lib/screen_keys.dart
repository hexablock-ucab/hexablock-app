import 'package:flutter/widgets.dart';

/// Keys that name each screen and control by its role.
///
/// Tests find a widget by its key, never by its text, because every text
/// is translated (NFR-07) and may change without the behavior changing.
abstract final class ScreenKeys {
  /// The first screen the player sees when the app starts.
  static const home = ValueKey<String>('screen.home');

  /// The settings screen.
  static const settings = ValueKey<String>('screen.settings');

  /// The screen a game card opens until the game exists.
  static const gameEntry = ValueKey<String>('screen.game-entry');

  /// The level select of a level game.
  static const levelSelect = ValueKey<String>('screen.level-select');

  /// The hexagon of level [level] on the level select.
  static ValueKey<String> level(int level) =>
      ValueKey<String>('level-select.$level');

  /// The pause button of a game screen.
  static const pauseButton = ValueKey<String>('game.pause');

  /// The panel at the end of a level.
  static const resultPanel = ValueKey<String>('game.result');

  /// The button that opens the next level.
  static const nextLevel = ValueKey<String>('game.result.next');

  /// The button that plays the level again.
  static const retryLevel = ValueKey<String>('game.result.retry');

  /// The board of a game screen.
  static const board = ValueKey<String>('game.board');

  /// The button of the home screen that opens the settings.
  static const settingsButton = ValueKey<String>('home.settings');

  /// The card of the game [gameId] on the home screen.
  static ValueKey<String> gameCard(String gameId) =>
      ValueKey<String>('home.game.$gameId');

  /// The saved-game badge on the home card of [gameId] (FR-16, FR-19).
  static ValueKey<String> savedGameBadge(String gameId) =>
      ValueKey<String>('home.game.$gameId.saved');

  /// The Continue card on the home screen (FR-19).
  static const continueCard = ValueKey<String>('home.continue');

  /// The Continue saved-level card on level select (FR-16).
  static const levelSelectContinueCard = ValueKey<String>(
    'level-select.continue',
  );

  /// The resume-or-new-game dialog when entering a variant with a save (FR-16).
  static const resumeDialog = ValueKey<String>('dialog.resume');

  /// The Continue button of the resume-or-new-game dialog.
  static const resumeContinue = ValueKey<String>('dialog.resume.continue');

  /// The New game button of the resume-or-new-game dialog.
  static const resumeNewGame = ValueKey<String>('dialog.resume.new-game');

  /// The undo button on the game screen.
  static const undoButton = ValueKey<String>('game.undo');

  /// The redo button on the game screen.
  static const redoButton = ValueKey<String>('game.redo');

  /// The rotate button on the game screen.
  static const rotateButton = ValueKey<String>('game.rotate');

  /// The notice banner on the game screen.
  static const noticeBanner = ValueKey<String>('game.notice');

  /// The hidden-board placeholder while a timed game is paused (FIT-6).
  static const boardHidden = ValueKey<String>('game.board-hidden');

  /// The music switch.
  static const musicSwitch = ValueKey<String>('settings.music');

  /// The effects switch.
  static const effectsSwitch = ValueKey<String>('settings.effects');

  /// The tile-symbols switch.
  static const symbolsSwitch = ValueKey<String>('settings.symbols');

  /// The option of [languageCode] in the language picker.
  static ValueKey<String> language(String languageCode) =>
      ValueKey<String>('settings.language.$languageCode');

  /// The option [choice] (`light`, `dark` or `system`) of the theme picker.
  static ValueKey<String> theme(String choice) =>
      ValueKey<String>('settings.theme.$choice');

  /// The credits screen.
  static const credits = ValueKey<String>('screen.credits');

  /// The row of the settings that opens the credits.
  static const creditsRow = ValueKey<String>('settings.credits');

  /// The row of the credits that opens the open-source licenses.
  static const openSourceLicenses = ValueKey<String>('credits.licenses');

  /// The version shown at the foot of the credits.
  static const appVersion = ValueKey<String>('credits.version');

  /// The title of the settings screen.
  static const settingsTitle = ValueKey<String>('settings.title');

  /// The pause menu.
  static const pauseMenu = ValueKey<String>('dialog.pause');

  /// The resume option of the pause menu.
  static const pauseResume = ValueKey<String>('dialog.pause.resume');

  /// The restart option of the pause menu.
  static const pauseRestart = ValueKey<String>('dialog.pause.restart');

  /// The quit option of the pause menu.
  static const pauseQuit = ValueKey<String>('dialog.pause.quit');

  /// The tile of tray [slot] on the game screen.
  static ValueKey<String> traySlot(int slot) => ValueKey<String>('tray.$slot');

  /// The rotate-left button of tray [slot] on the game screen (FIT-2).
  static ValueKey<String> trayRotateLeft(int slot) =>
      ValueKey<String>('tray.$slot.rotate-left');

  /// The rotate-right button of tray [slot] on the game screen (FIT-2).
  static ValueKey<String> trayRotateRight(int slot) =>
      ValueKey<String>('tray.$slot.rotate-right');

  /// The floating piece rendered above the finger during a drag (FR-32).
  static const draggedPiece = ValueKey<String>('game.dragged-piece');

  /// The leave confirmation.
  static const leaveConfirmation = ValueKey<String>('dialog.leave');

  /// The how-to-play option of the pause menu.
  static const pauseHowToPlay = ValueKey<String>('dialog.pause.how-to-play');

  /// The button that opens how to play.
  static const howToPlayButton = ValueKey<String>('how-to-play.open');

  /// The how-to-play modal.
  static const howToPlay = ValueKey<String>('dialog.how-to-play');

  /// The paused-clock chip of the how-to-play modal.
  static const howToPlayClock = ValueKey<String>('dialog.how-to-play.clock');

  /// The button that closes the how-to-play modal.
  static const howToPlayGotIt = ValueKey<String>('dialog.how-to-play.got-it');
}
