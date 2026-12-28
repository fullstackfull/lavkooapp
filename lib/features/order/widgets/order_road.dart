import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/order/order_stage.dart';
import 'package:syriapharmacy/theme/experience/garden_colors.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// The way of an order through the garden, from the shop to the door: a lamp stands at every
/// station, and is lit where the order has been. It stands on a stage, under a word that says the
/// same.
class OrderRoad extends StatelessWidget {
  const OrderRoad(
      {super.key, required this.reached, this.stations = 5, this.height = 104});

  /// How many of the [stations] are behind the order.
  final int reached;

  /// As many as [OrderStage.way] has; fewer where nothing is carried.
  final int stations;
  final double height;

  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);

    return ExcludeSemantics(
      child: RepaintBoundary(
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: TweenAnimationBuilder<double>(
            tween: Tween(
                begin: motion.distance > 0 ? 0 : null, end: reached.toDouble()),
            duration: motion.duration * 2.2,
            curve: motion.curve,
            builder: (context, lit, _) => CustomPaint(
              painter: _RoadPainter(
                lit: lit,
                last: stations - 1,
                isAtTheDoor: reached == stations,
                garden: LavkooLook.of(context).night.garden,
                isRtl: Directionality.of(context) == TextDirection.rtl,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoadPainter extends CustomPainter {
  const _RoadPainter(
      {required this.lit,
      required this.last,
      required this.isAtTheDoor,
      required this.garden,
      required this.isRtl});

  final double lit;
  final int last;
  final bool isAtTheDoor;
  final GardenColors garden;
  final bool isRtl;

  static const int _samples = 60;

  /// The road comes nearer on its way to the door, so all that stands on it grows.
  static double _nearness(double t) => .62 + .38 * t;

  static double _xOf(double t, Size size) =>
      20 + (size.width - 46) * math.pow(t, 1.1);

  static double _yOf(double t, Size size) =>
      size.height * (.62 + .24 * t) +
      math.sin(t * math.pi * 2.4) * size.height * .055;

  static double _breadth(double t) => 1.4 + 5.6 * math.pow(t, 1.5);

  Path _road(Size size, double from, double to) {
    final far = <Offset>[];
    final near = <Offset>[];
    for (var at = 0; at <= _samples; at++) {
      final t = from + (to - from) * at / _samples;
      final x = _xOf(t, size), y = _yOf(t, size), half = _breadth(t);
      far.add(Offset(x, y - half * .7));
      near.add(Offset(x, y + half));
    }
    return Path()..addPolygon([...far, ...near.reversed], true);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (isRtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    _hills(canvas, size);

    canvas.drawPath(_road(size, 0, 1), Paint()..color = garden.strongLine);
    final behind = ((lit - 1) / last).clamp(0.0, 1.0);
    if (behind > 0) {
      canvas.drawPath(
          _road(size, 0, behind),
          Paint()
            ..shader = LinearGradient(colors: [
              garden.sand.withValues(alpha: .55),
              garden.sandBright,
            ]).createShader(
                Rect.fromLTRB(0, 0, _xOf(behind, size), size.height)));
    }

    for (var station = 0; station < last; station++) {
      _lamp(canvas, size, station / last, (lit - station).clamp(0.0, 1.0));
    }
    _door(canvas, size, (lit - last).clamp(0.0, 1.0));
    if (lit > 0 && !isAtTheDoor) _walker(canvas, size, behind);
  }

  void _hills(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    canvas.drawPath(
        Path()
          ..moveTo(0, h * .56)
          ..cubicTo(w * .2, h * .38, w * .36, h * .4, w * .52, h * .52)
          ..cubicTo(w * .68, h * .62, w * .84, h * .4, w, h * .46)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close(),
        Paint()
          ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                garden.good.withValues(alpha: .12),
                garden.good.withValues(alpha: 0),
              ]).createShader(Offset.zero & size));
  }

  void _glow(Canvas canvas, Offset at, double radius, double strength) {
    if (strength <= 0) return;
    canvas.drawCircle(
        at,
        radius,
        Paint()
          ..shader = RadialGradient(colors: [
            garden.sandBright.withValues(alpha: .5 * strength),
            garden.sandBright.withValues(alpha: .14 * strength),
            garden.sandBright.withValues(alpha: 0),
          ], stops: const [
            0,
            .45,
            1
          ]).createShader(Rect.fromCircle(center: at, radius: radius)));
  }

  void _lamp(Canvas canvas, Size size, double t, double light) {
    final scale = _nearness(t) * size.height / 104;
    final foot =
        Offset(_xOf(t, size), _yOf(t, size) - _breadth(t) * .7 - 1.5 * scale);
    final glass = foot.translate(0, -40 * scale);
    _glow(canvas, glass, 34 * scale, light);

    final metal = Paint()
      ..color = Color.lerp(garden.rest, garden.sand, light)!
      ..strokeWidth = 2 * scale
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(foot, foot.translate(0, -31 * scale), metal)
      ..drawLine(
          foot.translate(-4 * scale, 0), foot.translate(4 * scale, 0), metal);
    final pane = RRect.fromRectAndCorners(
      Rect.fromCenter(center: glass, width: 11 * scale, height: 14 * scale),
      topLeft: Radius.circular(5.5 * scale),
      topRight: Radius.circular(5.5 * scale),
      bottomLeft: Radius.circular(2 * scale),
      bottomRight: Radius.circular(2 * scale),
    );
    canvas
      ..drawRRect(
          pane,
          Paint()
            ..color = Color.lerp(garden.sandBright.withValues(alpha: .06),
                garden.sandBright, light)!)
      ..drawRRect(
          pane,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4 * scale
            ..color = Color.lerp(garden.rest, garden.sand, light)!)
      ..drawLine(glass.translate(0, -7 * scale),
          glass.translate(0, -10 * scale), metal);
  }

  void _door(Canvas canvas, Size size, double light) {
    final scale = size.height / 104;
    final foot = Offset(_xOf(1, size), _yOf(1, size) + _breadth(1) * .4);
    final frame = Rect.fromLTRB(foot.dx - 17 * scale, foot.dy - 58 * scale,
        foot.dx + 17 * scale, foot.dy);
    _glow(canvas, frame.center, 58 * scale, light);

    final arch = RRect.fromRectAndCorners(frame,
        topLeft: Radius.circular(17 * scale),
        topRight: Radius.circular(17 * scale));
    canvas
      ..drawRRect(
          arch,
          Paint()
            ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(garden.sandBright.withValues(alpha: .04),
                      garden.sandBright, light)!,
                  Color.lerp(garden.sandBright.withValues(alpha: .1),
                      garden.sand, light)!,
                ]).createShader(frame))
      ..drawRRect(
          arch,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2 * scale
            ..color = Color.lerp(garden.rest, garden.sandBright, light)!);
    if (light < 1) {
      canvas.drawCircle(foot.translate(-9 * scale, -26 * scale), 1.8 * scale,
          Paint()..color = garden.rest);
      return;
    }
    // The road is mirrored for the other direction, and a tick never is.
    final side = isRtl ? scale : -scale;
    canvas.drawPath(
        Path()
          ..moveTo(foot.dx + 7 * side, foot.dy - 34 * scale)
          ..lineTo(foot.dx + 2 * side, foot.dy - 27 * scale)
          ..lineTo(foot.dx - 8 * side, foot.dy - 38 * scale),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3 * scale
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = garden.lampInk);
  }

  /// Where the order is now.
  void _walker(Canvas canvas, Size size, double t) {
    final at = Offset(_xOf(t, size), _yOf(t, size));
    final scale = _nearness(t) * size.height / 104;
    _glow(canvas, at, 20 * scale, .9);
    canvas
      ..drawCircle(at, 5.4 * scale, Paint()..color = garden.sandBright)
      ..drawCircle(at, 2.4 * scale, Paint()..color = garden.lampInk);
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.lit != lit ||
      old.last != last ||
      old.isAtTheDoor != isAtTheDoor ||
      old.garden != garden ||
      old.isRtl != isRtl;
}
