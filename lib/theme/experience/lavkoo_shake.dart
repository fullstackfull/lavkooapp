import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// Shakes its child once, shortly, each time [refusals] grows: the shop, or a field, said no. The
/// reason is told in words beside it.
class LavkooShake extends StatefulWidget {
  const LavkooShake({super.key, required this.refusals, required this.child});

  final int refusals;
  final Widget child;

  @override
  State<LavkooShake> createState() => _LavkooShakeState();
}

class _LavkooShakeState extends State<LavkooShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shaken = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 380));

  static const double _reach = 7;
  static const int _swings = 3;

  @override
  void didUpdateWidget(LavkooShake old) {
    super.didUpdateWidget(old);
    if (widget.refusals > old.refusals &&
        LavkooMotion.of(context).distance > 0) {
      _shaken.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shaken.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _shaken,
        builder: (context, child) => Transform.translate(
          offset: Offset(
              math.sin(_shaken.value * _swings * 2 * math.pi) *
                  _reach *
                  (1 - _shaken.value),
              0),
          child: child,
        ),
        child: widget.child,
      );
}
