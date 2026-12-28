import 'package:flutter/painting.dart';

/// The light round a lamp of the garden, strongest in its middle.
void paintGardenGlow(
    Canvas canvas, Offset at, double radius, double strength, Color light) {
  if (strength <= 0) return;
  canvas.drawCircle(
      at,
      radius,
      Paint()
        ..shader = RadialGradient(colors: [
          light.withValues(alpha: .62 * strength),
          light.withValues(alpha: .18 * strength),
          light.withValues(alpha: 0),
        ], stops: const [
          0,
          .38,
          1
        ]).createShader(Rect.fromCircle(center: at, radius: radius)));
}
