import 'package:hexablock_application/hexablock_application.dart';

import 'view_model.dart';

/// Sound, music, language, theme and tile-symbol settings (FR-09, FR-10,
/// FR-18).
///
/// Each change asks the current [Preferences] for a copy and hands it to the
/// use case; the screen redraws at once.
class SettingsViewModel extends ViewModel {
  /// A view model over the two preference use cases.
  SettingsViewModel(
    IGetPreferencesUseCase getPreferences,
    IChangePreferencesUseCase changePreferences,
  ) : _getPreferences = getPreferences,
      _changePreferences = changePreferences;

  final IGetPreferencesUseCase _getPreferences;
  final IChangePreferencesUseCase _changePreferences;
  Preferences _current = Preferences.firstLaunch('es');

  /// The preferences on screen.
  Preferences get current => _current;

  /// Reads the preferences and redraws.
  Future<void> load() async {
    _current = await _getPreferences.execute();
    notifyListeners();
  }

  /// Switches the music.
  Future<void> changeMusic(bool on) => _change(_current.withMusic(on));

  /// Switches the effects.
  Future<void> changeEffects(bool on) => _change(_current.withEffects(on));

  /// Turns the vibration [on] or off.
  Future<void> changeHaptics(bool on) => _change(_current.withHaptics(on));

  /// Picks the language.
  Future<void> changeLanguage(Language language) =>
      _change(_current.withLanguage(language));

  /// Picks the theme: light, dark or as the system.
  Future<void> changeTheme(ThemeChoice theme) =>
      _change(_current.withTheme(theme));

  /// Switches the tile symbols.
  Future<void> changeTileSymbols(bool on) =>
      _change(_current.withTileSymbols(on));

  /// Remembers that the how to play of [gameId] was shown (FR-17).
  Future<void> markHowToSeen(String gameId) =>
      _change(_current.withHowToSeen(gameId));

  Future<void> _change(Preferences next) async {
    _current = next;
    notifyListeners();
    await _changePreferences.execute(next);
  }
}
