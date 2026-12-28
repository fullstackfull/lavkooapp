import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// A product's photo that travels to and from its page, where the look and the phone let it. The
/// tag alone ties the two ends together; without movement each page simply shows its own.
///
/// On its way it is drawn a second time, so [child] holds no global key: one that is needed goes
/// round this.
class SharedPhoto extends StatelessWidget {
  const SharedPhoto({super.key, required this.tag, required this.child});

  final String tag;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);

    return HeroMode(
      enabled: motion.sharedImages && motion.moves(MotionFeature.productImage),
      child: Hero(
        tag: tag,
        createRectTween: (begin, end) =>
            MaterialRectCenterArcTween(begin: begin, end: end),
        flightShuttleBuilder: _onItsWay,
        child: child,
      ),
    );
  }

  /// The photo that sets out is there already; the one it becomes may still be on its way from the
  /// shop. So it travels as itself, and turns into the other only as it arrives.
  static Widget _onItsWay(BuildContext context, Animation<double> way,
      HeroFlightDirection direction, BuildContext from, BuildContext to) {
    Widget drawnAt(BuildContext place) =>
        InheritedTheme.captureAll(place, (place.widget as Hero).child);
    final isGoing = direction == HeroFlightDirection.push;
    final arrives = CurvedAnimation(
      parent: isGoing ? way : ReverseAnimation(way),
      curve: const Interval(.62, 1, curve: Curves.easeOut),
    );

    final photos = Stack(fit: StackFit.expand, children: [
      drawnAt(from),
      FadeTransition(opacity: arrives, child: drawnAt(to)),
    ]);
    // Round at its corners while it is a card's, and square where it fills its page.
    final corners = Tween<double>(begin: _cornersOfACard, end: 0).animate(way);
    return AnimatedBuilder(
      animation: way,
      builder: (context, photos) => ClipRRect(
          borderRadius: BorderRadius.circular(corners.value), child: photos),
      child: photos,
    );
  }

  static const double _cornersOfACard = 20;
}
