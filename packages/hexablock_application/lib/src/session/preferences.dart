import 'language.dart';

/// Sound, music, language, theme and tile-symbol preferences
/// (FR-09, FR-10, FR-18).
class Preferences {
  /// Creates the preferences.
  const Preferences({
    required this.musicOn,
    required this.effectsOn,
    required this.language,
    required this.darkTheme,
    required this.tileSymbols,
  });

  /// The preferences of a first launch: sound on, symbols off, and the
  /// language and theme the device gives.
  const Preferences.firstLaunch({
    required this.language,
    required this.darkTheme,
  }) : musicOn = true,
       effectsOn = true,
       tileSymbols = false;

  /// Whether the background music plays.
  final bool musicOn;

  /// Whether the sound effects play.
  final bool effectsOn;

  /// The language of every text.
  final Language language;

  /// Whether the dark theme is used; otherwise the light one.
  final bool darkTheme;

  /// Whether each tile shows the symbol of its color (NFR-07c).
  final bool tileSymbols;

  /// These preferences with the given values changed.
  Preferences copyWith({
    bool? musicOn,
    bool? effectsOn,
    Language? language,
    bool? darkTheme,
    bool? tileSymbols,
  }) => Preferences(
    musicOn: musicOn ?? this.musicOn,
    effectsOn: effectsOn ?? this.effectsOn,
    language: language ?? this.language,
    darkTheme: darkTheme ?? this.darkTheme,
    tileSymbols: tileSymbols ?? this.tileSymbols,
  );

  @override
  bool operator ==(Object other) =>
      other is Preferences &&
      other.musicOn == musicOn &&
      other.effectsOn == effectsOn &&
      other.language == language &&
      other.darkTheme == darkTheme &&
      other.tileSymbols == tileSymbols;

  @override
  int get hashCode =>
      Object.hash(musicOn, effectsOn, language, darkTheme, tileSymbols);
}
