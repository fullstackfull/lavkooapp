import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// A product's photo that travels to and from its page, where the look and the phone let it. The
/// tag alone ties the two ends together; without movement each page simply shows its own.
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
        child: child,
      ),
    );
  }
}
