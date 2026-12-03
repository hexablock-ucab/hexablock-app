/// The extension contract of a variant (C-20, NFR-01); an output port,
/// because the modules of layer 3 implement it.
///
/// This is the part the home screen needs. Starting, resuming and checking
/// a level, and the RANK-1 order, come in with the game sessions (E3–E6).
abstract interface class IVariantModule {
  /// The id of the game.
  String get gameId;

  /// The key of its name in the texts of the app.
  String get nameKey;

  /// The key of its rules (How to play, FR-17).
  String get rulesKey;

  /// Whether it is played by levels.
  bool get hasLevels;
}
