import 'package:material_ui/material_ui.dart';

/// Keeps the times of a transition with reduced motion: the system setting
/// otherwise cuts every animation to a twentieth, and the reduced versions
/// of the spec (§8) already have their own times.
mixin OwnTimes<T> on TransitionRoute<T> {
  @override
  AnimationController createAnimationController() => AnimationController(
    duration: transitionDuration,
    reverseDuration: reverseTransitionDuration,
    debugLabel: debugLabel,
    vsync: navigator!,
    animationBehavior: AnimationBehavior.preserve,
  );
}

/// The route of every screen of the app.
class OnixRoute<T> extends MaterialPageRoute<T> with OwnTimes<T> {
  /// The route of the screen [builder] makes.
  OnixRoute({required super.builder});
}
