import '../../session/preferences.dart';

/// Stored preferences (output port, NFR-02).
abstract interface class IPreferencesRepository {
  /// The stored preferences, or those of a first launch.
  Future<Preferences> load();

  /// Stores [preferences].
  Future<void> save(Preferences preferences);
}
