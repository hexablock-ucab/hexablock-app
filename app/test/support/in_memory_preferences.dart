import 'package:hexablock_application/hexablock_application.dart';

/// An in-memory [IPreferencesRepository] for the widget tests.
class InMemoryPreferences implements IPreferencesRepository {
  /// Starts with [stored].
  InMemoryPreferences(this.stored);

  /// What is stored.
  Preferences stored;

  @override
  Future<Preferences> load() async => stored;

  @override
  Future<void> save(Preferences preferences) async {
    stored = preferences;
  }
}
