import '../../session/preferences.dart';

/// The stored preferences (FR-09, FR-10, FR-18, NFR-02).
abstract interface class IPreferencesRepository {
  /// Whether preferences were stored; nothing is before the first launch
  /// ends.
  Future<bool> hasStored();

  /// The stored preferences; only while [hasStored].
  Future<Preferences> load();

  /// Stores [preferences].
  Future<void> save(Preferences preferences);
}
