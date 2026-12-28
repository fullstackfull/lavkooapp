import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// Something that hangs from above. It swings a little as the reader comes in, and then hangs still.
class LavkooHanging extends StatefulWidget {
  const LavkooHanging({super.key, required this.child, this.farthest = .026});

  final Widget child;

  /// How far off the plumb line it is at most, as an angle.
  final double farthest;

  @override
  State<LavkooHanging> createState() => _LavkooHangingState();
}

class _LavkooHangingState extends State<LavkooHanging>
    with SingleTickerProviderStateMixin {
  static const Duration _time = Duration(milliseconds: 1100);
  static const double _swings = 2.5;

  late final AnimationController _swing =
      AnimationController(vsync: this, duration: _time, value: 1);
  bool _hasCome = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasCome) return;
    _hasCome = true;
    if (LavkooMotion.of(context).moves(MotionFeature.page)) {
      _swing.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _swing.dispose();
    super.dispose();
  }

  /// It begins and ends on the plumb line.
  double get _angle =>
      widget.farthest *
      math.pow(1 - _swing.value, 2) *
      math.sin(_swing.value * _swings * 2 * math.pi);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _swing,
        builder: (context, child) => Transform.rotate(
            angle: _angle, alignment: Alignment.topCenter, child: child),
        child: widget.child,
      );
}

/// The two cords a thing hangs from, straight down from its upper edge.
class CordsPainter extends CustomPainter {
  const CordsPainter(this.color,
      {required this.drop,
      this.from = .36,
      this.hasEyes = false,
      this.hasNails = false});

  final Color color;
  final double drop;

  /// How far in from either side a cord hangs, as a part of the width.
  final double from;

  /// Whether each of them ends in an eye that is seen.
  final bool hasEyes;

  /// Whether each of them begins at a nail, where nothing above holds them.
  final bool hasNails;

  static const double _eye = 4;
  static const double _nail = 3.5;

  @override
  void paint(Canvas canvas, Size size) {
    final cord = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (final at in [size.width * from, size.width * (1 - from)]) {
      canvas.drawLine(Offset(at, 0), Offset(at, drop), cord);
      if (hasEyes) canvas.drawCircle(Offset(at, drop), _eye, cord);
      if (hasNails) {
        canvas.drawCircle(Offset(at, _nail), _nail, Paint()..color = color);
      }
    }
  }

  @override
  bool shouldRepaint(CordsPainter old) =>
      old.color != color ||
      old.drop != drop ||
      old.from != from ||
      old.hasEyes != hasEyes ||
      old.hasNails != hasNails;
}
