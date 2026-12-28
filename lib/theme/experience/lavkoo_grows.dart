import 'package:flutter/material.dart';

/// Makes room for a [child] that became larger or smaller, over [duration]; without any time the
/// room is there at once.
class LavkooGrows extends StatelessWidget {
  const LavkooGrows({
    super.key,
    required this.duration,
    this.curve = Curves.linear,
    this.alignment = Alignment.topCenter,
    this.clipBehavior = Clip.hardEdge,
    required this.child,
  });

  final Duration duration;
  final Curve curve;

  /// The part that stays where it is.
  final AlignmentGeometry alignment;
  final Clip clipBehavior;
  final Widget child;

  @override
  Widget build(BuildContext context) => duration == Duration.zero
      ? child
      : AnimatedSize(
          duration: duration,
          curve: curve,
          alignment: alignment,
          clipBehavior: clipBehavior,
          child: child,
        );
}
