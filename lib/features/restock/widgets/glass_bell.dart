import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/light_on_the_floor.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';

/// A photograph under a glass bell, the way one keeps what cannot be touched yet. While the glass is closed it is dim beneath it; once the
/// glass is lifted it stands in the light.
class GlassBell extends StatelessWidget {
  const GlassBell({super.key, required this.photo, this.lifted = 0});

  final Widget photo;

  /// From 0, closed, to 1, taken away.
  final double lifted;

  static const double _air = 9;
  static const double _dim = .5;

  /// How far the glass goes up until it is out of sight, in its own heights.
  static const double _way = .55;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final up = lifted.clamp(0.0, 1.0);

    return Stack(clipBehavior: Clip.none, children: [
      PositionedDirectional(
        start: 0,
        end: 0,
        bottom: -14,
        child: LightOnTheFloor(height: 14, strength: up),
      ),
      Positioned.fill(
        left: _air,
        right: _air,
        top: _GlassPainter.dome + _air,
        bottom: _GlassPainter.rim,
        child: LavkooWindow(
          outline: const NicheOutline(foot: 4),
          child: Opacity(opacity: _dim + (1 - _dim) * up, child: photo),
        ),
      ),
      Positioned.fill(
        child: IgnorePointer(
          child: FractionalTranslation(
            translation: Offset(0, -_way * up),
            child: Opacity(
              opacity: math.max(0, 1 - up * 1.4),
              child: CustomPaint(
                painter: _GlassPainter(
                  glass: look.isDark
                      ? look.garden.edgeLit
                      : const Color(0xFFFFFFFF),
                  edge: look.garden.sand,
                  brass: [look.garden.sandBright, look.garden.sand],
                ),
              ),
            ),
          ),
        ),
      ),
    ]);
  }
}

class _GlassPainter extends CustomPainter {
  const _GlassPainter(
      {required this.glass, required this.edge, required this.brass});

  final Color glass;
  final Color edge;
  final List<Color> brass;

  /// Where the glass begins, under its knob.
  static const double dome = 15;
  static const double rim = 7;
  static const double _knob = 6;

  @override
  void paint(Canvas canvas, Size size) {
    final body = Rect.fromLTRB(0, dome, size.width, size.height - rim);
    final arch = Path()
      ..moveTo(body.left, body.bottom)
      ..lineTo(body.left, body.top + body.width / 2)
      ..arcToPoint(Offset(body.right, body.top + body.width / 2),
          radius: Radius.circular(body.width / 2))
      ..lineTo(body.right, body.bottom)
      ..close();

    canvas
      ..drawPath(
          arch,
          Paint()
            ..shader = LinearGradient(colors: [
              glass.withValues(alpha: .34),
              glass.withValues(alpha: .04),
              glass.withValues(alpha: .16),
            ], stops: const [
              0,
              .45,
              1
            ]).createShader(body))
      ..drawPath(
          arch,
          Paint()
            ..color = edge.withValues(alpha: .7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.3);
    _drawShine(canvas, body);
    _drawBrass(canvas, size);
  }

  /// The light of the room on its shoulder and, weaker, on its other side.
  void _drawShine(Canvas canvas, Rect body) {
    final shine = Paint()
      ..color = glass.withValues(alpha: .85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    final round = body.width / 2;
    final shoulder = Rect.fromCircle(
        center: Offset(body.center.dx, body.top + round), radius: round - 9);

    canvas
      ..drawArc(shoulder, math.pi * 1.04, math.pi * .28, false, shine)
      ..drawLine(Offset(shoulder.left, shoulder.center.dy + 4),
          Offset(shoulder.left, shoulder.center.dy + body.height * .22), shine)
      ..drawLine(
          Offset(shoulder.right, body.bottom - body.height * .34),
          Offset(shoulder.right, body.bottom - body.height * .16),
          shine..color = glass.withValues(alpha: .4));
  }

  void _drawBrass(Canvas canvas, Size size) {
    final knob = Rect.fromCircle(
        center: Offset(size.width / 2, _knob + .5), radius: _knob);
    final foot =
        Rect.fromLTRB(-5, size.height - rim, size.width + 5, size.height);
    Paint metal(Rect box) => Paint()
      ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: brass)
          .createShader(box);

    canvas
      ..drawRect(
          Rect.fromLTRB(knob.center.dx - 2.5, knob.bottom - 2,
              knob.center.dx + 2.5, dome + 1),
          metal(knob))
      ..drawOval(knob, metal(knob))
      ..drawRRect(
          RRect.fromRectAndRadius(foot, const Radius.circular(3)), metal(foot));
  }

  @override
  bool shouldRepaint(_GlassPainter old) =>
      old.glass != glass || old.edge != edge || old.brass != brass;
}
