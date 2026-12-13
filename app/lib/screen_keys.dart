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

  /// A game being played.
  static const game = ValueKey<String>('screen.game');

  /// The entry of a game without levels.
  static const gameEntry = ValueKey<String>('screen.game-entry');

  /// The level select of a level game.
  static const levelSelect = ValueKey<String>('screen.level-select');

  /// The hexagon of level [level] on the level select.
  static ValueKey<String> level(int level) =>
      ValueKey<String>('level-select.$level');

  /// The pause button of a game screen.
  static const pauseButton = ValueKey<String>('game.pause');

  /// The back-to-home arrow of the game bar.
  static const backHome = ValueKey<String>('game.back-home');

  /// The bar of a game screen: back, name, subtitle, sync and buttons.
  static const hudBar = ValueKey<String>('game.bar');

  /// The subtitle of the game bar: the level or free play.
  static const hudSubtitle = ValueKey<String>('game.subtitle');

  /// The sync icon of the game bar.
  static const hudSync = ValueKey<String>('game.sync');

  /// The row of figures under the game bar.
  static const hudFigures = ValueKey<String>('game.figures');

  /// What every figure key of the HUD starts with.
  static const hudFigurePrefix = 'game.figure.';

  /// The figure of the HUD labelled [labelKey].
  static ValueKey<String> hudFigure(String labelKey) =>
      ValueKey<String>('$hudFigurePrefix$labelKey');

  /// The panel at the end of a level.
  static const resultPanel = ValueKey<String>('game.result');

  /// The star [index] of the result sheet.
  static ValueKey<String> resultStar(int index) =>
      ValueKey<String>('game.result.star.$index');

  /// The score of the result sheet.
  static const resultScore = ValueKey<String>('game.result.score');

  /// The button of the result sheet that leaves the game.
  static const resultLeave = ValueKey<String>('game.result.leave');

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

  /// The Play button on the home card of [gameId] (spec §6.2).
  static ValueKey<String> gamePlay(String gameId) =>
      ValueKey<String>('home.game.$gameId.play');

  /// The carousel of game cards on the home screen (spec §6.2).
  static const homeCarousel = ValueKey<String>('home.carousel');

  /// The dot [index] under the home carousel (spec §6.2).
  static ValueKey<String> carouselDot(int index) =>
      ValueKey<String>('home.dot.$index');

  /// The saved-game badge on the home card of [gameId] (FR-16, FR-19).
  static ValueKey<String> savedGameBadge(String gameId) =>
      ValueKey<String>('home.game.$gameId.saved');

  /// The Continue card on the home screen (FR-19).
  static const continueCard = ValueKey<String>('home.continue');

  /// The Continue saved-level card on level select (FR-16).
  static const levelDock = ValueKey<String>('level-select.dock');

  /// The button that starts the selected level.
  static const levelPlay = ValueKey<String>('level-select.play');

  /// The screen of the open-source licenses.
  static const licenses = ValueKey<String>('screen.licenses');

  /// The podium place [place] of the ranking, 1 to 3.
  static ValueKey<String> podiumPlace(int place) =>
      ValueKey<String>('leaderboard.podium.$place');

  /// The table row of the player ranked [rank].
  static ValueKey<String> leaderboardRow(int rank) =>
      ValueKey<String>('leaderboard.row.$rank');

  /// The table of the ranking.
  static const leaderboardTable = ValueKey<String>('leaderboard.table');

  /// The button that loads the next page of the ranking.
  static const leaderboardLoadMore = ValueKey<String>('leaderboard.more');

  /// The button that asks for the ranking again.
  static const leaderboardRetry = ValueKey<String>('leaderboard.retry');

  /// The loading screen.
  static const splash = ValueKey<String>('splash');

  /// What a lost game says over its board.
  static const defeatMessage = ValueKey<String>('game.defeat');

  /// The row of [package] on the licenses screen.
  static ValueKey<String> license(String package) =>
      ValueKey<String>('licenses.$package');

  /// The button that starts a game from its entry.
  static const entryPlay = ValueKey<String>('entry.play');

  /// The Continue button of the resume-or-new-game dialog.
  static const resumeContinue = ValueKey<String>('dialog.resume.continue');

  /// The New game button of the resume-or-new-game dialog.
  static const resumeNewGame = ValueKey<String>('dialog.resume.new-game');

  /// The undo button on the game screen.
  static const undoButton = ValueKey<String>('game.undo');

  /// The redo button on the game screen.
  static const redoButton = ValueKey<String>('game.redo');

  /// The notice banner on the game screen.
  static const noticeBanner = ValueKey<String>('game.notice');

  /// The hidden-board placeholder while a timed game is paused (FIT-6).
  static const boardHidden = ValueKey<String>('game.board-hidden');

  /// The music switch.
  static const musicSwitch = ValueKey<String>('settings.music');

  /// The effects switch.
  static const effectsSwitch = ValueKey<String>('settings.effects');

  /// The vibration switch.
  static const hapticsSwitch = ValueKey<String>('settings.haptics');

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

  /// The line of the pause menu that opens the settings.
  static const pauseSettings = ValueKey<String>('dialog.pause.settings');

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

  /// The hand that shows a first move to an idle player (FR-70).
  static const hint = ValueKey<String>('game.hint');

  /// The layer of the stage with everything that moves.
  static const movingLayer = ValueKey<String>('game.moving-layer');

  /// The floating piece rendered above the finger during a drag (FR-32).
  static const draggedPiece = ValueKey<String>('game.dragged-piece');

  /// The leave confirmation.
  static const leaveConfirmation = ValueKey<String>('dialog.leave');

  /// The how-to-play option of the pause menu.
  static const pauseHowToPlay = ValueKey<String>('dialog.pause.how-to-play');

  /// The button that opens how to play.
  static const howToPlayButton = ValueKey<String>('how-to-play.open');

  /// The option of [languageCode] in the language picker of how to play.
  static ValueKey<String> howToLanguage(String languageCode) =>
      ValueKey<String>('dialog.how-to-play.language.$languageCode');

  /// The how-to-play modal.
  static const howToPlay = ValueKey<String>('dialog.how-to-play');

  /// The paused-clock chip of the how-to-play modal.
  static const howToPlayClock = ValueKey<String>('dialog.how-to-play.clock');

  /// The button that closes the how-to-play modal.
  static const howToPlayGotIt = ValueKey<String>('dialog.how-to-play.got-it');

  /// The sync status chip on the home screen (FR-15, ADR-0009).
  static const homeSyncChip = ValueKey<String>('home.sync-chip');

  /// The leaderboard button on the home screen (FR-13).
  static const leaderboardButton = ValueKey<String>('home.leaderboard');

  /// The account row on the settings screen (FR-11).
  static const settingsAccountRow = ValueKey<String>('settings.account');

  /// The account screen (FR-11, mockups 20 and 21).
  static const account = ValueKey<String>('screen.account');

  /// The sign-in mode tab on the account screen.
  static const accountSignInTab = ValueKey<String>('account.tab.sign-in');

  /// The create-account mode tab on the account screen.
  static const accountCreateTab = ValueKey<String>('account.tab.create');

  /// The username text field on the create-account form.
  static const accountUsernameField = ValueKey<String>(
    'account.field.username',
  );

  /// The email text field on the account screen.
  static const accountEmailField = ValueKey<String>('account.field.email');

  /// The button that shows or hides the password.
  static const accountShowPassword = ValueKey<String>('account.password.show');

  /// The rosette of the account, with [initial] on its centre (empty for a
  /// guest).
  static ValueKey<String> accountRosette(String initial) =>
      ValueKey<String>('account.rosette.$initial');

  /// The password text field on the account screen.
  static const accountPasswordField = ValueKey<String>(
    'account.field.password',
  );

  /// The primary submit button on the account screen.
  static const accountSubmitButton = ValueKey<String>('account.submit');

  /// The continue-as-guest button on the account screen.
  static const accountGuestButton = ValueKey<String>('account.guest');

  /// The sign-out button when signed in.
  static const accountSignOutButton = ValueKey<String>('account.sign-out');

  /// The manual sync button when signed in.
  static const accountSyncNowButton = ValueKey<String>('account.sync-now');

  /// The leaderboard screen (FR-13, mockups 22 and 22b).
  static const leaderboard = ValueKey<String>('screen.leaderboard');

  /// The variant tab [gameId] on the leaderboard screen.
  static ValueKey<String> leaderboardGameTab(String gameId) =>
      ValueKey<String>('leaderboard.game.$gameId');

  /// The per-level scope toggle on the leaderboard screen.
  static const leaderboardByLevelTab = ValueKey<String>(
    'leaderboard.scope.level',
  );

  /// The global scope toggle on the leaderboard screen.
  static const leaderboardGlobalTab = ValueKey<String>(
    'leaderboard.scope.global',
  );

  /// The level selector dropdown on the leaderboard screen.
  static const leaderboardLevelPicker = ValueKey<String>(
    'leaderboard.level-picker',
  );

  /// The offline notice on the leaderboard screen.
  static const leaderboardOfflineCard = ValueKey<String>('leaderboard.offline');

  /// The note saying the ranking shown is the one loaded before.
  static const leaderboardStaleNote = Key('leaderboard-stale-note');

  /// The note that invites a guest to sign in, over a ranking.
  static const leaderboardSignInNote = Key('leaderboard-sign-in-note');

  /// The button of that note.
  static const leaderboardSignInButton = Key('leaderboard-sign-in-button');

  /// The pinned row of the signed-in player on the leaderboard screen.
  static const leaderboardMyRow = ValueKey<String>('leaderboard.my-row');

  /// The combo label over the Lines board (spec §7.3).
  static const comboLabel = ValueKey<String>('game.combo-label');
}
