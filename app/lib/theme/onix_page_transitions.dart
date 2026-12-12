import 'package:material_ui/material_ui.dart';

import 'onix_motion.dart';

/// How one screen gives way to another (spec §8, `ui.pantalla`): the new
/// screen fades in while it grows from .98 of its size, or only fades, in
/// less time, with reduced motion.
class OnixPageTransitions extends PageTransitionsBuilder {
  /// The transition of every screen.
  const OnixPageTransitions();

  static const double _from = .98;

  @override
  Duration get transitionDuration => OnixMotion.screen;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return FadeTransition(
        opacity: animation.drive(
          CurveTween(
            curve: Interval(
              0,
              OnixMotion.reducedScreen.inMilliseconds /
                  OnixMotion.screen.inMilliseconds,
            ),
          ),
        ),
        child: child,
      );
    }
    final eased = animation.drive(CurveTween(curve: OnixMotion.easeOutCubic));
    return FadeTransition(
      opacity: eased,
      child: ScaleTransition(
        scale: eased.drive(Tween(begin: _from, end: 1)),
        child: child,
      ),
    );
  }
}
