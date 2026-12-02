import 'package:hexablock_application/hexablock_application.dart';

import 'view_model.dart';

/// Sound, music, language, theme and tile-symbol settings
/// (FR-09, FR-10, FR-18).
///
/// The app's root also listens to it, so a new language or theme applies
/// to every screen at once.
class SettingsViewModel extends ViewModel {
  /// Creates the view model.
  SettingsViewModel(this._preferences);

  final ChangePreferencesUseCase _preferences;

  /// The preferences in use, once [load] finishes.
  Preferences? current;

  /// Reads the preferences.
  Future<void> load() async {
    current = await _preferences.current();
    notifyListeners();
  }

  /// Switches the background music.
  Future<void> changeMusic({required bool on}) =>
      _change((p) => p.copyWith(musicOn: on));

  /// Switches the sound effects.
  Future<void> changeEffects({required bool on}) =>
      _change((p) => p.copyWith(effectsOn: on));

  /// Picks the language of every text.
  Future<void> changeLanguage(Language language) =>
      _change((p) => p.copyWith(language: language));

  /// Picks the dark or the light theme.
  Future<void> changeTheme({required bool dark}) =>
      _change((p) => p.copyWith(darkTheme: dark));

  /// Switches the symbols on the tiles.
  Future<void> changeTileSymbols({required bool on}) =>
      _change((p) => p.copyWith(tileSymbols: on));

  Future<void> _change(Preferences Function(Preferences) edit) async {
    final before = current ?? await _preferences.current();
    final after = edit(before);
    current = after;
    notifyListeners();
    await _preferences.update(after);
  }
}
