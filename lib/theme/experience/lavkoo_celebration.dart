import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// One short shower of petals behind [child], for a thing the server has already confirmed. Only a
/// theme that asks for celebrations has it, and only where things may move.
class LavkooCelebration extends StatefulWidget {
  const LavkooCelebration({super.key, required this.child});

  final Widget child;

  @override
  State<LavkooCelebration> createState() => _LavkooCelebrationState();
}

class _LavkooCelebrationState extends State<LavkooCelebration>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shower = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_shower.isDismissed &&
        LavkooMotion.of(context).moves(MotionFeature.celebration)) {
      _shower.forward();
    }
  }

  @override
  void dispose() {
    _shower.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.maybeOf(context)?.palette;
    if (palette == null) return widget.child;

    return CustomPaint(
      painter: _Petals(
          _shower, [palette.accent, palette.highlight, palette.success]),
      child: widget.child,
    );
  }
}

class _Petals extends CustomPainter {
  _Petals(this.time, this.colors) : super(repaint: time);

  final Animation<double> time;
  final List<Color> colors;

  static const int _count = 22;

  @override
  void paint(Canvas canvas, Size size) {
    if (time.value == 0 || time.value == 1) return;
    final middle = size.center(Offset.zero);
    final out = Curves.easeOutCubic.transform(time.value);

    for (var i = 0; i < _count; i++) {
      final way = 2 * math.pi * i / _count + i % 3 * .2;
      final reach = 70.0 + i % 4 * 22;
      final place = middle +
          Offset(math.cos(way) * reach, math.sin(way) * reach * .7) * out +
          Offset(0, 46 * time.value * time.value);
      canvas
        ..save()
        ..translate(place.dx, place.dy)
        ..rotate(way + time.value * 3)
        ..drawOval(
          const Rect.fromLTWH(-4, -2, 8, 4),
          Paint()
            ..color =
                colors[i % colors.length].withValues(alpha: 1 - time.value),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_Petals old) => old.time != time || old.colors != colors;
}
