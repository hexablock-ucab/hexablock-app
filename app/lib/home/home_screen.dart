import 'package:material_ui/material_ui.dart';

import '../screen_keys.dart';

/// Placeholder home screen until the game selection screen exists.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      key: ScreenKeys.home,
      body: Center(child: Text('HexaBlock Suite')),
    );
  }
}
