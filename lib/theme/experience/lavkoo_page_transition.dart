import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// One page over another: it gathers in while it rises a little, and the page beneath stays where
/// it was. A shopper who asked for stillness gets the page at once.
class LavkooPageTransitionsBuilder extends PageTransitionsBuilder {
  const LavkooPageTransitionsBuilder(this.duration);

  /// The theme's own time for a page, which a photo travelling between two pages takes too.
  final Duration duration;

  @override
  Duration get transitionDuration => duration;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final motion = LavkooMotion.of(context);
    if (!motion.allows(MotionFeature.page)) return child;

    final height = MediaQuery.sizeOf(context).height;

    return FadeTransition(
      opacity: animation.drive(
          CurveTween(curve: const Interval(0, .6, curve: Curves.easeOut))),
      child: SlideTransition(
        position: animation.drive(Tween<Offset>(
          begin: Offset(0, height == 0 ? 0 : motion.distance / height),
          end: Offset.zero,
        ).chain(CurveTween(curve: motion.curve))),
        child: child,
      ),
    );
  }
}
