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

  /// The button of the home screen that opens the settings.
  static const settingsButton = ValueKey<String>('home.settings');

  /// The card of the game [gameId] on the home screen.
  static ValueKey<String> gameCard(String gameId) =>
      ValueKey<String>('home.game.$gameId');

  /// The music switch.
  static const musicSwitch = ValueKey<String>('settings.music');

  /// The effects switch.
  static const effectsSwitch = ValueKey<String>('settings.effects');

  /// The tile-symbols switch.
  static const symbolsSwitch = ValueKey<String>('settings.symbols');

  /// The option of [languageCode] in the language picker.
  static ValueKey<String> language(String languageCode) =>
      ValueKey<String>('settings.language.$languageCode');

  /// The dark or light option of the theme picker.
  static ValueKey<String> theme({required bool dark}) =>
      ValueKey<String>('settings.theme.${dark ? 'dark' : 'light'}');

  /// The title of the settings screen.
  static const settingsTitle = ValueKey<String>('settings.title');

  /// The pause menu.
  static const pauseMenu = ValueKey<String>('dialog.pause');

  /// The quit option of the pause menu.
  static const pauseQuit = ValueKey<String>('dialog.pause.quit');

  /// The leave confirmation.
  static const leaveConfirmation = ValueKey<String>('dialog.leave');
}
