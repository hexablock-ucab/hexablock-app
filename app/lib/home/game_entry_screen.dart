import 'package:material_ui/material_ui.dart';

import '../common/how_to_play.dart';
import '../common/onix/onix_background.dart';
import '../l10n/app_strings.dart';
import '../screen_keys.dart';

/// What a game card opens until the game itself exists (E3 to E6).
class GameEntryScreen extends StatelessWidget {
  /// Creates the screen for the game named by [nameKey]; [howTo] is how it
  /// is played, when the app knows it.
  const GameEntryScreen({required this.nameKey, this.howTo, super.key});

  /// The translation key of the game's name.
  final String nameKey;

  /// How the game is played (FR-17).
  final HowToPlay? howTo;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return OnixScaffold(
      key: ScreenKeys.gameEntry,
      appBar: AppBar(
        title: Text(strings.text(nameKey)),
        actions: [if (howTo case final howTo?) HowToPlayButton(howTo)],
      ),
      body: Center(child: Text(strings.text('noValue'))),
    );
  }
}
