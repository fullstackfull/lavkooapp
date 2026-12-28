import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';

/// A product's photo that travels to and from its page, where the look and the phone let it. The
/// tag alone ties the two ends together; without movement each page simply shows its own.
///
/// On its way it is drawn a second time, so [child] holds no global key: one that is needed goes
/// round this. Its outline goes over from the [LavkooWindow] it leaves to the one it comes to.
class SharedPhoto extends StatelessWidget {
  const SharedPhoto({super.key, required this.tag, required this.child});

  final String tag;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    assert(child.key is! GlobalKey, 'The key goes round the photo');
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

    final (card, page) = isGoing ? (from, to) : (to, from);
    return ClipRRect(
      clipper: _WindowOnItsWay(
        way,
        from: _windowOf(card),
        to: _windowOf(page),
        direction: Directionality.of(from),
      ),
      child: Stack(fit: StackFit.expand, children: [
        drawnAt(from),
        FadeTransition(opacity: arrives, child: drawnAt(to)),
      ]),
    );
  }

  static PaneOutline _windowOf(BuildContext place) {
    final window = place.findAncestorWidgetOfExactType<LavkooWindow>();
    return window != null && window.outline.isRound
        ? window.outline
        : const RoundOutline(BorderRadius.zero);
  }
}

/// The outline of the window a photo leaves, as it becomes the one it goes to.
class _WindowOnItsWay extends CustomClipper<RRect> {
  const _WindowOnItsWay(this.way,
      {required this.from, required this.to, required this.direction})
      : super(reclip: way);

  final Animation<double> way;
  final PaneOutline from;
  final PaneOutline to;
  final TextDirection direction;

  @override
  RRect getClip(Size size) {
    final box = Offset.zero & size;
    return RRect.lerp(from.roundOf(box, direction), to.roundOf(box, direction),
        way.value.clamp(0, 1))!;
  }

  @override
  bool shouldReclip(_WindowOnItsWay old) =>
      old.way != way ||
      old.from != from ||
      old.to != to ||
      old.direction != direction;
}
