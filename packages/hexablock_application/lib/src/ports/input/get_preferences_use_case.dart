import '../../session/preferences.dart';

/// Read the preferences: sound, music, language, theme and tile symbols
/// (FR-09, FR-10, FR-18).
abstract interface class IGetPreferencesUseCase {
  /// The current preferences.
  Future<Preferences> execute();
}
