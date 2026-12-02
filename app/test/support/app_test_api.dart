import 'package:flutter_test/flutter_test.dart';
import 'package:hexablock_app/composition_root.dart';
import 'package:hexablock_app/screen_keys.dart';

/// Testing API of the app (AGENTS.md §5): the only place in the widget and
/// navigation tests that knows the composition root, the fakes of the ports
/// and how a screen is found.
///
/// When the composition root starts taking adapters, `givenThe...` methods
/// pass in-memory fakes here, and an Object Mother builds the saved data
/// they start with. A change in the wiring changes this file only.
class AppTestApi {
  AppTestApi(this._tester);

  final WidgetTester _tester;
  CompositionRoot _root = const CompositionRoot();

  /// A fresh installation: no saved progress, no session, default preferences.
  AppTestApi givenAFreshInstallation() {
    _root = const CompositionRoot();
    return this;
  }

  Future<void> whenThePlayerStartsTheApp() async {
    await _tester.pumpWidget(_root.buildApp());
    await _tester.pumpAndSettle();
  }

  void thenTheHomeScreenIsShown() {
    expect(find.byKey(ScreenKeys.home), findsOneWidget);
  }
}
