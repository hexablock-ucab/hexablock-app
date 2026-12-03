import 'package:flutter/widgets.dart';
import 'package:hexablock_adapters/hexablock_adapters.dart';
import 'package:hexablock_application/hexablock_application.dart';
import 'package:hexablock_engine/hexablock_engine.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'common/how_to_play.dart';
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

  /// How each game is played (FR-17, mockups 19 to 19d); only Hexa Fit has
  /// a clock to stop and a stars rule to tell.
  static const Map<String, HowToPlay> _howTo = {
    'hexa-lines': (
      gameId: 'hexa-lines',
      nameKey: 'gameLines',
      stepKeys: ['howToLinesStep1', 'howToLinesStep2', 'howToLinesStep3'],
      starsKey: '',
      stopsClock: false,
    ),
    'hexa-fit': (
      gameId: 'hexa-fit',
      nameKey: 'gameFit',
      stepKeys: ['howToFitStep1', 'howToFitStep2', 'howToFitStep3'],
      starsKey: 'howToFitStars',
      stopsClock: true,
    ),
    'hexa-sort': (
      gameId: 'hexa-sort',
      nameKey: 'gameSort',
      stepKeys: ['howToSortStep1', 'howToSortStep2', 'howToSortStep3'],
      starsKey: '',
      stopsClock: false,
    ),
    'hexa-merge': (
      gameId: 'hexa-merge',
      nameKey: 'gameMerge',
      stepKeys: ['howToMergeStep1', 'howToMergeStep2', 'howToMergeStep3'],
      starsKey: '',
      stopsClock: false,
    ),
  };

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
      howTo: _howTo,
    );
  }

  /// The level games the screen can already play, until the game session
  /// of E2 starts them (scaffolding). The counts are the bundled levels.
  static Map<String, PreviewLevels> _previews() {
    final topologies = TopologyRegistry()..register(HexTopology());
    const levels = LevelMapper();
    const reader = FlutterAssetReader();
    const clock = SystemClock();
    String file(String game, int level) =>
        'assets/levels/$game/$game-${level.toString().padLeft(3, '0')}.json';
    return {
      'hexa-fit': (
        levelCount: 15,
        hintKey: 'levelSelectFitHint',
        open: (level) async {
          final fit = FitLevelMapper(
            topologies,
            levels,
          ).toLevel(await reader.readText(file('hexa-fit', level)));
          return EnginePreviewGame(
            const GameAssembler().newGame(HexaFitFactory(fit, clock)),
            const FitPresenter(),
            clock,
          );
        },
      ),
      'hexa-sort': (
        levelCount: 10,
        hintKey: 'levelSelectSortHint',
        open: (level) async {
          final sort = SortLevelMapper(
            topologies,
            levels,
          ).toLevel(await reader.readText(file('hexa-sort', level)));
          return EnginePreviewGame(
            const GameAssembler().newGame(HexaSortFactory(sort, Mulberry32(0))),
            const SortPresenter(),
            clock,
          );
        },
      ),
    };
  }
}
