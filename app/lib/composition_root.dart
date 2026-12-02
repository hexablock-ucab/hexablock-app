import 'package:flutter/widgets.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';

import 'hexablock_app.dart';
import 'platform/shared_preferences_repository.dart';
import 'platform/silent_audio_output.dart';
import 'variants/listed_game.dart';

/// The only place that creates and wires the objects of the app.
///
/// Dependencies are wired by hand, with no dependency injection or state
/// management library (ADR-0003, ADR-0007). Tests pass in-memory ports.
class CompositionRoot {
  /// Creates the root; [preferences] and [audio] replace the device's.
  CompositionRoot({this.preferences, IAudioOutput? audio})
    : _audio = audio ?? const SilentAudioOutput();

  /// The stored preferences; null means the device's `shared_preferences`.
  final IPreferencesRepository? preferences;

  final IAudioOutput _audio;

  /// The games of the suite, in the order of the home screen (mockup 01).
  /// Each game task replaces its entry with its module.
  static const List<ListedGame> _games = [
    ListedGame(
      gameId: 'hexa-lines',
      nameKey: 'gameLines',
      rulesKey: 'homeLinesDescription',
      hasLevels: false,
    ),
    ListedGame(
      gameId: 'hexa-fit',
      nameKey: 'gameFit',
      rulesKey: 'homeFitDescription',
      hasLevels: true,
    ),
    ListedGame(
      gameId: 'hexa-sort',
      nameKey: 'gameSort',
      rulesKey: 'homeSortDescription',
      hasLevels: true,
    ),
    ListedGame(
      gameId: 'hexa-merge',
      nameKey: 'gameMerge',
      rulesKey: 'homeMergeDescription',
      hasLevels: false,
    ),
  ];

  /// Builds the root widget with every dependency it needs.
  Widget buildApp() {
    final device = WidgetsFlutterBinding.ensureInitialized().platformDispatcher;
    final store =
        preferences ??
        SharedPreferencesRepository(
          deviceLanguage: device.locale.languageCode == 'en'
              ? Language.en
              : Language.es,
          deviceDark: device.platformBrightness == Brightness.dark,
        );
    final registry = VariantRegistry();
    for (final game in _games) {
      registry.register(game);
    }
    return HexaBlockApp(
      settings: SettingsViewModel(PreferencesService(store, _audio)),
      home: HomeViewModel(CatalogService(registry)),
    );
  }
}
