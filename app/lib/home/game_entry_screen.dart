import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import '../screen_keys.dart';

/// What a game card opens until the game itself exists (E3 to E6).
class GameEntryScreen extends StatelessWidget {
  /// Creates the screen for the game named by [nameKey].
  const GameEntryScreen({required this.nameKey, super.key});

  /// The translation key of the game's name.
  final String nameKey;

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    return Scaffold(
      key: ScreenKeys.gameEntry,
      appBar: AppBar(title: Text(strings.text(nameKey))),
      body: Center(child: Text(strings.text('noValue'))),
    );
  }
}
