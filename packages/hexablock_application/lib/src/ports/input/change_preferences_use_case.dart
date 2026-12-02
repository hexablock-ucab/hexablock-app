import '../../session/preferences.dart';

/// Read and change sound, music, language, theme and tile symbols
/// (input port, FR-09, FR-10, FR-18).
abstract interface class ChangePreferencesUseCase {
  /// The preferences in use.
  Future<Preferences> current();

  /// Stores [preferences] and applies them.
  Future<void> update(Preferences preferences);
}
