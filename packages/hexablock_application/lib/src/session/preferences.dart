import 'language.dart';
import 'theme_choice.dart';

/// Sound, music, language, theme and tile-symbol preferences (FR-09, FR-10,
/// FR-18).
///
/// Immutable: each `with…` answers a copy with one value changed. Every
/// combination of values is valid.
class Preferences {
  /// Preferences with every value given.
  const Preferences(
    bool musicOn,
    bool effectsOn,
    Language language,
    ThemeChoice theme,
    bool tileSymbols,
  ) : _musicOn = musicOn,
      _effectsOn = effectsOn,
      _language = language,
      _theme = theme,
      _tileSymbols = tileSymbols;

  /// The preferences of the first launch: the phone's language when it is
  /// Spanish or English, else Spanish; the theme as the system; music and
  /// effects on; symbols off.
  static Preferences firstLaunch(String deviceLanguage) => Preferences(
    true,
    true,
    deviceLanguage == 'en' ? Language.en : Language.es,
    ThemeChoice.system,
    false,
  );

  final bool _musicOn;
  final bool _effectsOn;
  final Language _language;
  final ThemeChoice _theme;
  final bool _tileSymbols;

  /// Whether the music plays.
  bool get musicOn => _musicOn;

  /// Whether the sound effects play.
  bool get effectsOn => _effectsOn;

  /// The language of the texts.
  Language get language => _language;

  /// The theme the player chose.
  ThemeChoice get theme => _theme;

  /// Whether tiles show a symbol besides their color.
  bool get tileSymbols => _tileSymbols;

  /// A copy with the music [on] or off.
  Preferences withMusic(bool on) =>
      Preferences(on, _effectsOn, _language, _theme, _tileSymbols);

  /// A copy with the effects [on] or off.
  Preferences withEffects(bool on) =>
      Preferences(_musicOn, on, _language, _theme, _tileSymbols);

  /// A copy in [language].
  Preferences withLanguage(Language language) =>
      Preferences(_musicOn, _effectsOn, language, _theme, _tileSymbols);

  /// A copy with [theme].
  Preferences withTheme(ThemeChoice theme) =>
      Preferences(_musicOn, _effectsOn, _language, theme, _tileSymbols);

  /// A copy with the tile symbols [on] or off.
  Preferences withTileSymbols(bool on) =>
      Preferences(_musicOn, _effectsOn, _language, _theme, on);

  @override
  bool operator ==(Object other) =>
      other is Preferences &&
      other._musicOn == _musicOn &&
      other._effectsOn == _effectsOn &&
      other._language == _language &&
      other._theme == _theme &&
      other._tileSymbols == _tileSymbols;

  @override
  int get hashCode =>
      Object.hash(_musicOn, _effectsOn, _language, _theme, _tileSymbols);
}
