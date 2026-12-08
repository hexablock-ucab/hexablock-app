import 'language.dart';
import 'theme_choice.dart';

/// Sound, music, language, theme and tile-symbol preferences, and the games
/// whose how to play the player has already seen (FR-09, FR-10, FR-17,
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
    bool tileSymbols, [
    Set<String> howToSeen = const {},
  ]) : _musicOn = musicOn,
       _effectsOn = effectsOn,
       _language = language,
       _theme = theme,
       _tileSymbols = tileSymbols,
       _howToSeen = howToSeen;

  /// The preferences of the first launch: the phone's language when it is
  /// Spanish or English, else Spanish; the theme as the system; music and
  /// effects on; symbols off; no how to play seen yet.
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
  final Set<String> _howToSeen;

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

  /// The ids of the games whose how to play was already shown.
  Set<String> get howToSeen => Set.unmodifiable(_howToSeen);

  /// Whether the how to play of [gameId] was already shown (FR-17).
  bool hasSeenHowTo(String gameId) => _howToSeen.contains(gameId);

  /// A copy where the how to play of [gameId] was shown.
  Preferences withHowToSeen(String gameId) => Preferences(
    _musicOn,
    _effectsOn,
    _language,
    _theme,
    _tileSymbols,
    {..._howToSeen, gameId},
  );

  /// A copy with the music [on] or off.
  Preferences withMusic(bool on) =>
      Preferences(on, _effectsOn, _language, _theme, _tileSymbols, _howToSeen);

  /// A copy with the effects [on] or off.
  Preferences withEffects(bool on) =>
      Preferences(_musicOn, on, _language, _theme, _tileSymbols, _howToSeen);

  /// A copy in [language].
  Preferences withLanguage(Language language) => Preferences(
    _musicOn,
    _effectsOn,
    language,
    _theme,
    _tileSymbols,
    _howToSeen,
  );

  /// A copy with [theme].
  Preferences withTheme(ThemeChoice theme) => Preferences(
    _musicOn,
    _effectsOn,
    _language,
    theme,
    _tileSymbols,
    _howToSeen,
  );

  /// A copy with the tile symbols [on] or off.
  Preferences withTileSymbols(bool on) =>
      Preferences(_musicOn, _effectsOn, _language, _theme, on, _howToSeen);

  @override
  bool operator ==(Object other) =>
      other is Preferences &&
      other._musicOn == _musicOn &&
      other._effectsOn == _effectsOn &&
      other._language == _language &&
      other._theme == _theme &&
      other._tileSymbols == _tileSymbols &&
      other._howToSeen.length == _howToSeen.length &&
      other._howToSeen.containsAll(_howToSeen);

  @override
  int get hashCode => Object.hash(
    _musicOn,
    _effectsOn,
    _language,
    _theme,
    _tileSymbols,
    Object.hashAllUnordered(_howToSeen),
  );
}
