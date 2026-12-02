import 'package:flutter/widgets.dart';

/// Keys that name each screen by its role.
///
/// Tests find a screen by its key, never by its text, because every text
/// is translated (NFR-07) and may change without the behavior changing.
abstract final class ScreenKeys {
  /// The first screen the player sees when the app starts.
  static const home = ValueKey<String>('screen.home');
}
