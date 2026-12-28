import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// The time of a deal as a candle of the old kind that hours were told by: it is marked at every quarter of its height, and stands as high as
/// there is time left.
class DealCandle extends StatelessWidget {
  const DealCandle({super.key, required this.left});

  /// How much of its time the deal still has, from none to 1.
  final double left;

  static const Size size = Size(92, 226);

  /// The share of the time from [start] to [end] that is left now. Without a beginning it has all of it.
  static double leftOf(DateTime? start, DateTime end) {
    if (start == null || !end.isAfter(start)) return 1;
    final whole = end.difference(start).inSeconds;

    return (end.difference(DateTime.now()).inSeconds / whole).clamp(0.0, 1.0);
  }

  /// Where its flame is, from the top of its place.
  static double flameAt(double left) =>
      _CandlePainter.foot - _CandlePainter.highOf(left) - 24;

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;

    return ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          size: size,
          painter: _CandlePainter(
            left: left,
            wax: Color.lerp(
                night.garden.sandBright, night.experience.light.surface, .45)!,
            light: night.garden.sandBright,
            metal: night.garden.sand,
            dark: night.experience.light.text,
          ),
        ),
      ),
    );
  }
}

class _CandlePainter extends CustomPainter {
  const _CandlePainter({
    required this.left,
    required this.wax,
    required this.light,
    required this.metal,
    required this.dark,
  });

  final double left;
  final Color wax;
  final Color light;
  final Color metal;
  final Color dark;

  static const double foot = 212;
  static const double _wide = 38;
  static const double _whole = 162;

  /// What always stands, as long as it burns.
  static const double _least = 16;

  /// How far under the flame the first mark can be read.
  static const double _clear = 12;

  static double highOf(double left) => math.max(_least, _whole * left);

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.width / 2;
    final top = foot - highOf(left);

    _drawGlow(canvas, Offset(middle, top - 24));
    _drawDish(canvas, middle);
    _drawWax(canvas, middle, top);
    _drawMarks(canvas, middle, top);
    _drawFlame(canvas, Offset(middle, top - 8));
  }

  void _drawGlow(Canvas canvas, Offset flame) {
    const reach = 128.0;
    canvas.drawCircle(
      flame,
      reach,
      Paint()
        ..shader = RadialGradient(colors: [
          light.withValues(alpha: .42),
          light.withValues(alpha: .12),
          light.withValues(alpha: 0),
        ], stops: const [
          0,
          .42,
          1
        ]).createShader(Rect.fromCircle(center: flame, radius: reach)),
    );
  }

  void _drawDish(Canvas canvas, double middle) {
    final dish =
        Rect.fromCenter(center: Offset(middle, foot), width: 84, height: 20);
    canvas
      ..drawOval(
          dish.translate(0, 5), Paint()..color = Color.lerp(metal, dark, .55)!)
      ..drawOval(
          dish,
          Paint()
            ..shader = LinearGradient(colors: [
              Color.lerp(metal, dark, .3)!,
              light,
              metal,
            ]).createShader(dish))
      ..drawOval(
          Rect.fromCenter(center: Offset(middle, foot), width: 60, height: 12),
          Paint()..color = Color.lerp(metal, dark, .42)!);
  }

  /// Of the four quarters those that are still left.
  void _drawMarks(Canvas canvas, double middle, double top) {
    final mark = Paint()
      ..color = metal
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (var quarter = 1; quarter < 4; quarter++) {
      final at = foot - _whole * quarter / 4;
      if (at < top + _clear) return;
      canvas.drawArc(
          Rect.fromCenter(center: Offset(middle, at), width: _wide, height: 7),
          0,
          math.pi,
          false,
          mark);
    }
  }

  void _drawWax(Canvas canvas, double middle, double top) {
    final body =
        Rect.fromLTRB(middle - _wide / 2, top, middle + _wide / 2, foot + 2);
    final round = RRect.fromRectAndCorners(body,
        topLeft: const Radius.circular(9),
        topRight: const Radius.circular(9),
        bottomLeft: const Radius.circular(5),
        bottomRight: const Radius.circular(5));
    final shaded = Paint()
      ..shader = LinearGradient(colors: [
        Color.lerp(wax, metal, .5)!,
        wax,
        Color.lerp(wax, metal, .25)!,
        Color.lerp(wax, metal, .72)!,
      ], stops: const [
        0,
        .34,
        .66,
        1
      ]).createShader(body);

    canvas
      ..drawRRect(round, shaded)
      ..drawPath(_drop(body.left + 8, top + 3, 8, 26), Paint()..color = wax)
      ..drawPath(_drop(body.right - 9, top + 3, 7, 15),
          Paint()..color = Color.lerp(wax, metal, .3)!)
      ..drawOval(
          Rect.fromCenter(
              center: Offset(middle, top + 3), width: _wide - 3, height: 9),
          Paint()..color = Color.lerp(wax, light, .5)!)
      ..drawLine(
          Offset(middle, top + 3),
          Offset(middle, top - 9),
          Paint()
            ..color = dark
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round);
  }

  /// Wax that ran down the side and stood still there.
  Path _drop(double x, double top, double wide, double long) => Path()
    ..moveTo(x - wide / 2, top)
    ..lineTo(x - wide / 2, top + long - wide / 2)
    ..arcToPoint(Offset(x + wide / 2, top + long - wide / 2),
        radius: Radius.circular(wide / 2), clockwise: false)
    ..lineTo(x + wide / 2, top)
    ..close();

  void _drawFlame(Canvas canvas, Offset foot) {
    const high = 36.0;
    const wide = 9.0;
    final flame = Path()
      ..moveTo(foot.dx, foot.dy - high)
      ..cubicTo(foot.dx + 2, foot.dy - high * .66, foot.dx + wide,
          foot.dy - high * .48, foot.dx + wide, foot.dy - high * .24)
      ..arcToPoint(Offset(foot.dx - wide, foot.dy - high * .24),
          radius: const Radius.circular(wide))
      ..cubicTo(foot.dx - wide, foot.dy - high * .48, foot.dx - 2,
          foot.dy - high * .66, foot.dx, foot.dy - high)
      ..close();
    final heart = Offset(foot.dx, foot.dy - high * .24);

    canvas.drawPath(
      flame,
      Paint()
        ..shader = RadialGradient(colors: [
          wax,
          light,
          metal,
        ], stops: const [
          .12,
          .5,
          1
        ]).createShader(Rect.fromCircle(center: heart, radius: high * .74)),
    );
  }

  @override
  bool shouldRepaint(_CandlePainter old) =>
      old.left != left ||
      old.wax != wax ||
      old.light != light ||
      old.metal != metal ||
      old.dark != dark;
}
