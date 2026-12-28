import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// The light that falls out of a door or a window onto the floor before it. It is as wide as what it falls out of, and spreads beyond it.
class LightOnTheFloor extends StatelessWidget {
  const LightOnTheFloor({super.key, this.height = 22, this.strength = 1});

  final double height;

  /// From 0, where it is dark inside, to 1.
  final double strength;

  static const double _byNight = .5;
  static const double _byDay = .95;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return CustomPaint(
      size: Size(double.infinity, height),
      painter: _LightPainter(look.night.garden.sandBright.withValues(
          alpha: (look.isDark ? _byNight : _byDay) * strength.clamp(0.0, 1.0))),
    );
  }
}

class _LightPainter extends CustomPainter {
  const _LightPainter(this.light);

  final Color light;

  static const double _spread = 14;

  @override
  void paint(Canvas canvas, Size size) {
    if (light.a == 0) return;
    final floor = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width + _spread, size.height)
      ..lineTo(-_spread, size.height)
      ..close();
    canvas.drawPath(
      floor,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [light, light.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(_LightPainter old) => old.light != light;
}
