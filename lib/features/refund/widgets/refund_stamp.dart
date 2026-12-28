import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What the shop has said to a request, stamped on its paper: a dotted ring while nobody has answered, a whole one afterwards.
class RefundStamp extends StatelessWidget {
  const RefundStamp(this.status, {super.key, this.size = 116});

  final String status;
  final double size;

  static const double _turn = -.17;
  static const double _fallsFrom = 1.6;

  bool get _isAnswered => status != 'pending';

  @override
  Widget build(BuildContext context) {
    final garden = LavkooLook.of(context).garden;
    final motion = LavkooMotion.of(context);
    final ink = switch (status) {
      'pending' => garden.sandText,
      'rejected' => garden.back,
      _ => garden.good,
    };

    return TweenAnimationBuilder<double>(
      tween:
          Tween(begin: _isAnswered && motion.distance > 0 ? 0 : null, end: 1),
      duration: motion.duration * 1.6,
      curve: Curves.easeInCubic,
      builder: (context, down, child) => Opacity(
        opacity: down.clamp(0.0, 1.0),
        child: Transform.rotate(
          angle: _turn,
          child: Transform.scale(
              scale: _fallsFrom + (1 - _fallsFrom) * down, child: child),
        ),
      ),
      child: CustomPaint(
        painter: _RingPainter(ink, isWhole: _isAnswered),
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: SizedBox(
              width: size * .66,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: size * .72),
                  child: Text(getTranslated(status, context) ?? status,
                      textAlign: TextAlign.center,
                      style: tajawalBlack.copyWith(
                          fontSize: 17, height: 1.25, color: ink)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.ink, {required this.isWhole});

  final Color ink;
  final bool isWhole;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = size.center(Offset.zero);
    final radius = size.width / 2 - 3;
    final line = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    if (!isWhole) {
      final dot = Paint()..color = ink;
      const dots = 34;
      for (var at = 0; at < dots; at++) {
        canvas.drawCircle(
            centre + Offset.fromDirection(at * 2 * math.pi / dots, radius),
            1.7,
            dot);
      }
      return;
    }
    canvas
      ..drawCircle(centre, radius, line..strokeWidth = 3)
      ..drawCircle(centre, radius - 7, line..strokeWidth = 1.2);
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.ink != ink || old.isWhole != isWhole;
}
