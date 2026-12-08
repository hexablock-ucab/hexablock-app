import '../../session/preferences.dart';

/// Change sound, music, language, theme or tile symbols (FR-09, FR-10,
/// FR-18).
abstract interface class IChangePreferencesUseCase {
  /// Stores [preferences] and applies them.
  Future<void> execute(Preferences preferences);
}
