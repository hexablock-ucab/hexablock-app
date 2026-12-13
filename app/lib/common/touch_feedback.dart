import 'package:flutter/widgets.dart';

import '../platform/game_feedback.dart';

/// Gives the controls under it the [feedback] of the app.
class FeedbackScope extends InheritedWidget {
  /// Gives [feedback] to [child].
  const FeedbackScope({
    required this.feedback,
    required super.child,
    super.key,
  });

  /// What the player feels and hears.
  final GameFeedback feedback;

  @override
  bool updateShouldNotify(FeedbackScope oldWidget) =>
      oldWidget.feedback != feedback;
}

/// The answer of a control to a touch (spec §10.3). Without a
/// [FeedbackScope] above, the control works in silence.
extension TouchFeedback on BuildContext {
  /// [action] with the sound of a button; null stays null (disabled).
  VoidCallback? tapped(VoidCallback? action) => action == null
      ? null
      : () {
          _give(GameMoment.tap);
          action();
        };

  /// [choose] with the sound of a button, for a control that gives a value.
  ValueChanged<T>? chosen<T>(ValueChanged<T>? choose) => choose == null
      ? null
      : (value) {
          _give(GameMoment.tap);
          choose(value);
        };

  /// [change] with the sound of a switch, always while the effects are on:
  /// before it goes off and after it goes on, so the switch of the effects
  /// itself is heard both ways.
  ValueChanged<bool> switched(ValueChanged<bool> change) => (value) {
    if (!value) {
      _give(GameMoment.toggle);
    }
    change(value);
    if (value) {
      _give(GameMoment.toggle);
    }
  };

  void _give(GameMoment moment) =>
      getInheritedWidgetOfExactType<FeedbackScope>()?.feedback.give(moment);
}
