/// The extension contract of a game (C-20, C-22, NFR-01).
///
/// Each game registers one; the home screen reads only these members, so a
/// fifth game adds a module and changes no screen. The engine task (E2) adds
/// `startSession` and `resumeSession`.
abstract interface class VariantModule {
  /// The game, such as `hexa-fit`.
  String get gameId;

  /// The translation key of the game's name.
  String get nameKey;

  /// The translation key of the game's rules summary.
  String get rulesKey;

  /// Whether the game is played level by level.
  bool get hasLevels;
}
