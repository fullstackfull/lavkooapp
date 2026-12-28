import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_ground.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// One page over another: the light goes out on the page beneath, and comes up on the new one while
/// that rises a little. The two are never read through each other. A shopper who asked for stillness
/// gets the page at once, and the one beneath as soon as they go back.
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

    return Stack(fit: StackFit.expand, children: [
      _GroundWhile(
        animation,
        child: FadeTransition(
          opacity: animation.drive(CurveTween(curve: _goesOut)),
          child: const LavkooGround(child: SizedBox.expand()),
        ),
      ),
      FadeTransition(
        opacity: animation.drive(CurveTween(curve: _comesUp)),
        child: SlideTransition(
          position: animation.drive(Tween<Offset>(
            begin: Offset(0, height == 0 ? 0 : motion.distance / height),
            end: Offset.zero,
          ).chain(CurveTween(curve: motion.curve))),
          child: child,
        ),
      ),
    ]);
  }

  static const Curve _goesOut = Interval(0, .38, curve: Curves.easeOut);
  static const Curve _comesUp = Interval(.36, .88, curve: Curves.easeOut);
}

/// A page that stays where it is and is shown again, such as that of a tab: its light comes up. The
/// first one is there at once.
class LavkooComesUp extends StatefulWidget {
  const LavkooComesUp({super.key, required this.isShown, required this.child});

  final bool isShown;
  final Widget child;

  @override
  State<LavkooComesUp> createState() => _LavkooComesUpState();
}

class _LavkooComesUpState extends State<LavkooComesUp>
    with SingleTickerProviderStateMixin {
  late final AnimationController _light =
      AnimationController(vsync: this, value: 1);

  @override
  void didUpdateWidget(LavkooComesUp old) {
    super.didUpdateWidget(old);
    if (!widget.isShown || old.isShown) return;
    final time = LavkooMotion.of(context).time(MotionFeature.page, .5);
    if (time == Duration.zero) return;
    _light
      ..duration = time
      ..forward(from: 0);
  }

  @override
  void dispose() {
    _light.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      Stack(fit: StackFit.passthrough, children: [
        _GroundWhile(_light,
            child: const LavkooGround(child: SizedBox.expand())),
        FadeTransition(
          opacity: _light.drive(CurveTween(curve: Curves.easeOut)),
          child: widget.child,
        ),
      ]);
}

/// The ground under a page only while the page [comes] up over it.
class _GroundWhile extends StatelessWidget {
  const _GroundWhile(this.comes, {required this.child});

  final Animation<double> comes;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: comes,
        builder: (context, ground) => comes.isCompleted
            ? const SizedBox.shrink()
            : Positioned.fill(child: ground!),
        child: child,
      );
}
