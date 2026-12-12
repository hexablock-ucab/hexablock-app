import 'language.dart';
import 'theme_choice.dart';

/// Sound, music, vibration, language, theme and tile-symbol preferences, and
/// the games whose how to play the player has already seen (FR-09, FR-10,
/// FR-17, FR-18).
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
    bool hapticsOn = true,
  ]) : _musicOn = musicOn,
       _effectsOn = effectsOn,
       _language = language,
       _theme = theme,
       _tileSymbols = tileSymbols,
       _howToSeen = howToSeen,
       _hapticsOn = hapticsOn;

  /// The preferences of the first launch: the phone's language when it is
  /// Spanish or English, else Spanish; the theme as the system; music,
  /// effects and vibration on; symbols off; no how to play seen yet.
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
  final bool _hapticsOn;

  /// Whether the music plays.
  bool get musicOn => _musicOn;

  /// Whether the sound effects play.
  bool get effectsOn => _effectsOn;

  /// Whether the phone vibrates with the player's actions.
  bool get hapticsOn => _hapticsOn;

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
  Preferences withHowToSeen(String gameId) =>
      _copy(howToSeen: {..._howToSeen, gameId});

  /// A copy with the music [on] or off.
  Preferences withMusic(bool on) => _copy(musicOn: on);

  /// A copy with the effects [on] or off.
  Preferences withEffects(bool on) => _copy(effectsOn: on);

  /// A copy with the vibration [on] or off.
  Preferences withHaptics(bool on) => _copy(hapticsOn: on);

  /// A copy in [language].
  Preferences withLanguage(Language language) => _copy(language: language);

  /// A copy with [theme].
  Preferences withTheme(ThemeChoice theme) => _copy(theme: theme);

  /// A copy with the tile symbols [on] or off.
  Preferences withTileSymbols(bool on) => _copy(tileSymbols: on);

  Preferences _copy({
    bool? musicOn,
    bool? effectsOn,
    Language? language,
    ThemeChoice? theme,
    bool? tileSymbols,
    Set<String>? howToSeen,
    bool? hapticsOn,
  }) => Preferences(
    musicOn ?? _musicOn,
    effectsOn ?? _effectsOn,
    language ?? _language,
    theme ?? _theme,
    tileSymbols ?? _tileSymbols,
    howToSeen ?? _howToSeen,
    hapticsOn ?? _hapticsOn,
  );

  @override
  bool operator ==(Object other) =>
      other is Preferences &&
      other._musicOn == _musicOn &&
      other._effectsOn == _effectsOn &&
      other._language == _language &&
      other._theme == _theme &&
      other._tileSymbols == _tileSymbols &&
      other._hapticsOn == _hapticsOn &&
      other._howToSeen.length == _howToSeen.length &&
      other._howToSeen.containsAll(_howToSeen);

  @override
  int get hashCode => Object.hash(
    _musicOn,
    _effectsOn,
    _language,
    _theme,
    _tileSymbols,
    _hapticsOn,
    Object.hashAllUnordered(_howToSeen),
  );
}
