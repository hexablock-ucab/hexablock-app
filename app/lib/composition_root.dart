import 'package:flutter/widgets.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'game/preview_game.dart';
import 'hexablock_app.dart';
import 'platform/flutter_asset_reader.dart';
import 'platform/shared_preferences_store.dart';
import 'platform/silent_audio_output.dart';
import 'platform/system_clock.dart';
import 'variants/listed_game.dart';

/// The only place that creates and wires the objects of the app.
///
/// Dependencies are wired by hand, with no dependency injection or state
/// management library (ADR-0003, ADR-0007). Tests pass in-memory ports.
class CompositionRoot {
  /// Creates the root; [store], [audio] and [deviceLanguage] replace the
  /// device's.
  CompositionRoot({this.store, IAudioOutput? audio, this.deviceLanguage})
    : _audio = audio ?? const SilentAudioOutput();

  /// Where the preferences are kept; null means the device's
  /// `shared_preferences`.
  final IKeyValueStore? store;

  /// The phone's language code; null means the device's.
  final String? deviceLanguage;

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
    final preferences = KeyValuePreferencesRepository(
      store ?? SharedPreferencesStore(SharedPreferencesAsync()),
    );
    final registry = VariantRegistry();
    for (final game in _games) {
      registry.register(game);
    }
    return HexaBlockApp(
      settings: SettingsViewModel(
        GetPreferencesUseCase(
          preferences,
          _audio,
          deviceLanguage ?? device.locale.languageCode,
        ),
        ChangePreferencesUseCase(preferences, _audio),
      ),
      home: HomeViewModel(ListGamesUseCase(registry)),
      previews: _previews(),
    );
  }

  /// The level games the screen can already play, on their first level,
  /// until the game session of E2 starts them (scaffolding).
  static Map<String, Future<PreviewGame> Function()> _previews() {
    final topologies = TopologyRegistry()..register(HexTopology());
    const levels = LevelMapper();
    const reader = FlutterAssetReader();
    return {
      'hexa-fit': () async {
        final level = FitLevelMapper(topologies, levels).toLevel(
          await reader.readText('assets/levels/hexa-fit/hexa-fit-001.json'),
        );
        return EnginePreviewGame(
          const GameAssembler().newGame(
            HexaFitFactory(level, const SystemClock()),
          ),
          const FitPresenter(),
        );
      },
      'hexa-sort': () async {
        final level = SortLevelMapper(topologies, levels).toLevel(
          await reader.readText('assets/levels/hexa-sort/hexa-sort-001.json'),
        );
        return EnginePreviewGame(
          const GameAssembler().newGame(HexaSortFactory(level, Mulberry32(0))),
          const SortPresenter(),
        );
      },
    };
  }
}
