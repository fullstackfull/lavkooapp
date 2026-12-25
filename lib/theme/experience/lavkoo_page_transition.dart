import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// One page over another: it gathers in while it rises a little, and the page beneath stays where
/// it was. A shopper who asked for stillness gets the page at once, and the one beneath as soon as they
/// go back.
class LavkooPageTransitionsBuilder extends PageTransitionsBuilder {
  const LavkooPageTransitionsBuilder(this.duration);

  /// The theme's own time for a page, which a photo travelling between two pages takes too.
  final Duration duration;

  @override
  Duration get transitionDuration => duration;

  /// None where neither a page nor the photo that travels between two of them may move.
  static Duration timeOf(LavkooMotion motion) =>
      motion.allows(MotionFeature.page) ||
              motion.allows(MotionFeature.productImage)
          ? motion.duration
          : Duration.zero;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) =>
      comeIn(context, animation, child);

  static Widget comeIn(
      BuildContext context, Animation<double> animation, Widget child) {
    final motion = LavkooMotion.of(context);
    if (!motion.allows(MotionFeature.page)) {
      // A photo may still be on its way back: the page it leaves is gone before it lands.
      return AnimatedBuilder(
        animation: animation,
        child: child,
        builder: (context, child) => Opacity(
            opacity: animation.status == AnimationStatus.reverse ? 0 : 1,
            child: child),
      );
    }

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
