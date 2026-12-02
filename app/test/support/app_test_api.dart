import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/composition_root.dart';
import 'package:hexablock_app/l10n/app_strings.dart';
import 'package:hexablock_app/screen_keys.dart';
import 'package:hexablock_application/hexablock_application.dart';

import 'in_memory_preferences.dart';

/// Testing API of the app (AGENTS.md §5): the only place in the widget and
/// navigation tests that knows the composition root, the fakes of the ports
/// and how a screen is found. A change in the wiring changes this file only.
class AppTestApi {
  AppTestApi(this._tester);

  final WidgetTester _tester;
  InMemoryPreferences _preferences = InMemoryPreferences(
    const Preferences.firstLaunch(language: Language.es, darkTheme: true),
  );

  /// The games the home screen lists, in order.
  static const List<String> games = [
    'hexa-lines',
    'hexa-fit',
    'hexa-sort',
    'hexa-merge',
  ];

  /// A fresh installation: no saved progress, no session, default preferences.
  AppTestApi givenAFreshInstallation() {
    _preferences = InMemoryPreferences(
      const Preferences.firstLaunch(language: Language.es, darkTheme: true),
    );
    return this;
  }

  /// Preferences saved earlier with [language] and [darkTheme].
  AppTestApi givenSavedPreferences({
    required Language language,
    bool darkTheme = true,
  }) {
    _preferences = InMemoryPreferences(
      Preferences.firstLaunch(language: language, darkTheme: darkTheme),
    );
    return this;
  }

  /// A phone screen of 360 × 780 dp (NFR-07d).
  AppTestApi givenASmallPhone() {
    _tester.view.physicalSize = const Size(360, 780);
    _tester.view.devicePixelRatio = 1;
    addTearDown(_tester.view.reset);
    return this;
  }

  Future<void> whenThePlayerStartsTheApp() async {
    await _tester.pumpWidget(
      CompositionRoot(preferences: _preferences).buildApp(),
    );
    await _tester.pumpAndSettle();
  }

  Future<void> whenThePlayerOpensTheSettings() =>
      _tap(ScreenKeys.settingsButton);

  Future<void> whenThePlayerOpensTheGame(String gameId) =>
      _tap(ScreenKeys.gameCard(gameId));

  Future<void> whenThePlayerPicksTheLanguage(String languageCode) =>
      _tap(ScreenKeys.language(languageCode));

  Future<void> whenThePlayerPicksTheLightTheme() =>
      _tap(ScreenKeys.theme(dark: false));

  Future<void> whenThePlayerGoesBack() async {
    await _tester.pageBack();
    await _tester.pumpAndSettle();
  }

  Future<void> _tap(Key key) async {
    await _tester.ensureVisible(find.byKey(key));
    await _tester.tap(find.byKey(key));
    await _tester.pumpAndSettle();
  }

  void thenTheHomeScreenIsShown() {
    expect(find.byKey(ScreenKeys.home), findsOneWidget);
  }

  void thenTheSettingsScreenIsShown() {
    expect(find.byKey(ScreenKeys.settings), findsOneWidget);
  }

  void thenTheGameScreenIsShown() {
    expect(find.byKey(ScreenKeys.gameEntry), findsOneWidget);
  }

  /// One card per game, in [games] order.
  void thenEveryGameHasACard() {
    final tops = [
      for (final id in games)
        _tester.getTopLeft(find.byKey(ScreenKeys.gameCard(id))).dy,
    ];
    expect(tops, orderedEquals([...tops]..sort()));
  }

  /// The settings title is in [language], and [language] is stored.
  void thenTheSettingsAreIn(Language language) {
    final title = _tester.widget<Text>(find.byKey(ScreenKeys.settingsTitle));
    expect(title.data, AppStrings(language).text('settingsTitle'));
    expect(_preferences.stored.language, language);
  }

  void thenTheLightThemeIsStored() {
    expect(_preferences.stored.darkTheme, isFalse);
  }

  /// Nothing overflowed while drawing (NFR-07d, NFR-07e).
  void thenNothingOverflows() {
    expect(_tester.takeException(), isNull);
  }

  /// The settings button is at least 48 × 48 dp (NFR-07b).
  void thenTheSettingsButtonIsLargeEnough() {
    final size = _tester.getSize(find.byKey(ScreenKeys.settingsButton));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
  }
}
