import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// The flower of light: it opens once, petal after petal, round a check, when the shop has said
/// yes to an order. It is drawn only after that answer.
class LavkooFlower extends StatefulWidget {
  const LavkooFlower({super.key, this.size = 300, this.label});

  final double size;

  /// What it means, for a screen reader.
  final String? label;

  static const Duration time = Duration(milliseconds: 1300);

  @override
  State<LavkooFlower> createState() => _LavkooFlowerState();
}

class _LavkooFlowerState extends State<LavkooFlower>
    with SingleTickerProviderStateMixin {
  late final AnimationController _open =
      AnimationController(vsync: this, duration: LavkooFlower.time);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_open.value > 0) return;
    if (LavkooMotion.of(context).distance > 0) {
      _open.forward();
    } else {
      _open.value = 1;
    }
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    return Semantics(
      label: widget.label,
      image: true,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _FlowerPainter(_open, look),
        ),
      ),
    );
  }
}

class _FlowerPainter extends CustomPainter {
  _FlowerPainter(this.open, this.look) : super(repaint: open);

  final Animation<double> open;
  final LavkooLook look;

  static const int _petals = 10;
  static const double _drawn = 360;

  static final Path _outer = Path()
    ..moveTo(0, -20)
    ..cubicTo(-30, -58, -26, -118, 0, -152)
    ..cubicTo(26, -118, 30, -58, 0, -20)
    ..close();
  static final Path _inner = Path()
    ..moveTo(0, -16)
    ..cubicTo(-19, -40, -17, -78, 0, -100)
    ..cubicTo(17, -78, 19, -40, 0, -16)
    ..close();
  static final Path _check = Path()
    ..moveTo(-15, 1)
    ..lineTo(-5, 11)
    ..lineTo(16, -11);

  @override
  void paint(Canvas canvas, Size size) {
    final garden = look.garden;
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.width / _drawn);
    final glow = Curves.easeOut.transform(open.value);
    const halo = Rect.fromLTRB(-176, -176, 176, 176);
    canvas.drawCircle(
      Offset.zero,
      176,
      Paint()
        ..shader = RadialGradient(colors: [
          garden.sand.withValues(alpha: (look.isDark ? .5 : .42) * glow),
          garden.sand.withValues(alpha: 0),
        ]).createShader(halo),
    );
    _paintPetals(canvas, _outer, garden.lampCard.colors, delay: 0, turn: 0);
    _paintPetals(canvas, _inner, [garden.goodBright, garden.good],
        delay: .16, turn: math.pi / _petals);
    _paintHeart(canvas);
  }

  void _paintPetals(Canvas canvas, Path petal, List<Color> light,
      {required double delay, required double turn}) {
    const reach = Rect.fromLTRB(-30, -152, 30, -16);
    for (int at = 0; at < _petals; at++) {
      final from = delay + at * .035;
      final grown =
          Curves.easeOutBack.transform(((open.value - from) / .5).clamp(0, 1));
      if (grown <= 0) continue;
      canvas
        ..save()
        ..rotate(turn + at * 2 * math.pi / _petals)
        ..scale(grown)
        ..drawPath(
            petal,
            Paint()
              ..shader = LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [
                  light.first.withValues(alpha: .95),
                  light.last.withValues(alpha: .6),
                  light.last.withValues(alpha: .1),
                ],
                stops: const [0, .6, 1],
              ).createShader(reach))
        ..restore();
    }
  }

  void _paintHeart(Canvas canvas) {
    final garden = look.garden;
    final grown =
        Curves.easeOutBack.transform(((open.value - .42) / .3).clamp(0, 1));
    const disc = Rect.fromLTRB(-37, -37, 37, 37);
    canvas.drawCircle(Offset.zero, 37 * grown,
        Paint()..shader = garden.lampCard.createShader(disc));
    final drawn = ((open.value - .62) / .3).clamp(0.0, 1.0);
    if (drawn == 0) return;
    final way = _check.computeMetrics().first;
    canvas.drawPath(
      way.extractPath(0, way.length * drawn),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = garden.lampCardInk,
    );
  }

  @override
  bool shouldRepaint(_FlowerPainter old) => old.look != look;
}
