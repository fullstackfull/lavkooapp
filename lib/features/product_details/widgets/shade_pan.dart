import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';

/// A shade as it lies in its pan, lit from above. The one that is chosen has a ring round it, one of
/// which nothing is left is crossed through.
class ShadePan extends StatelessWidget {
  const ShadePan({
    super.key,
    required this.shade,
    required this.isChosen,
    required this.onTap,
    this.isGone = false,
  });

  final ColorModel shade;
  final bool isChosen;
  final bool isGone;
  final VoidCallback onTap;

  static const double size = 48;

  @override
  Widget build(BuildContext context) => LavkooPress(
        onTap: () {
          LavkooTouch.selection();
          onTap();
        },
        outline: RoundOutline.all(size / 2),
        label: shade.name,
        isSelected: isChosen,
        gives: .9,
        child: SizedBox.square(
          dimension: size,
          child: PanInItsWell(
              colour: colourOf(shade.code), isChosen: isChosen, isGone: isGone),
        ),
      );

  /// A shade the shop gave without a colour that can be read is grey.
  static Color colourOf(String? code) {
    final value = (code?.length ?? 0) < 7
        ? null
        : int.tryParse('ff${code!.substring(1, 7)}', radix: 16);
    return Color(value ?? 0xFF9AA39E);
  }
}

/// The pan alone, round which the ring comes when it is chosen.
class PanInItsWell extends StatelessWidget {
  const PanInItsWell({
    super.key,
    required this.colour,
    required this.isChosen,
    this.isGone = false,
  });

  final Color colour;
  final bool isChosen;
  final bool isGone;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: isChosen ? 1 : 0),
        duration: LavkooMotion.of(context).duration * .6,
        curve: Curves.easeOut,
        builder: (context, ring, _) => CustomPaint(
          painter: PanOfColour(colour,
              look: LavkooLook.of(context), ring: ring, isGone: isGone),
        ),
      );
}

class PanOfColour extends CustomPainter {
  const PanOfColour(this.colour,
      {required this.look, this.ring = 0, this.isGone = false});

  final Color colour;
  final LavkooLook look;

  /// How much of the ring round it is there, from 0 to 1.
  final double ring;
  final bool isGone;

  static const double _air = 5;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - _air + (1 - ring);
    final pan = Rect.fromCircle(center: middle, radius: radius);

    canvas
      ..drawCircle(
          middle,
          radius,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-.35, -.55),
              radius: 1.15,
              colors: [
                Color.lerp(colour, Colors.white, .26)!,
                colour,
                Color.lerp(colour, Colors.black, .16)!,
              ],
              stops: const [0, .45, 1],
            ).createShader(pan))
      ..drawCircle(
          middle,
          radius - .5,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = look.garden.strongLine);
    if (ring > 0) {
      canvas.drawCircle(
          middle,
          size.shortestSide / 2 - 1.25,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..color = look.garden.sand.withValues(alpha: ring));
    }
    if (isGone) _paintGone(canvas, middle, radius);
  }

  void _paintGone(Canvas canvas, Offset middle, double radius) {
    final reach = Offset.fromDirection(-math.pi / 4, radius);
    for (final (colour, width) in [
      (look.palette.background, 4.5),
      (look.palette.text, 1.6),
    ]) {
      canvas.drawLine(
          middle - reach,
          middle + reach,
          Paint()
            ..strokeWidth = width
            ..color = colour);
    }
  }

  @override
  bool shouldRepaint(PanOfColour old) =>
      old.colour != colour ||
      old.look != look ||
      old.ring != ring ||
      old.isGone != isGone;
}
