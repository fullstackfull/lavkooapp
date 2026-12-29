import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// How far a thing has come, told by the texture it is filled with, so that it is read without its
/// colour as well. The same in the three products of LAVKOO, and never without a word beside it.
enum LavkooFill {
  /// New, or waiting: a powder.
  dots,

  /// Confirmed: satin.
  hatch,

  /// Being prepared: gloss, with one highlight.
  gloss,

  /// On its way: cream.
  solid,

  /// Arrived, or done.
  done,

  /// Cancelled, failed or sent back.
  outline,
}

/// A small field painted with [fill]: the mark before the word of a state, a part of a bar.
class LavkooFilled extends StatelessWidget {
  const LavkooFilled(this.fill, {super.key, this.size = const Size.square(14)});

  final LavkooFill fill;
  final Size size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(
          size: size,
          painter: _FillPainter(fill, LavkooLook.of(context)),
        ),
      );
}

class _FillPainter extends CustomPainter {
  const _FillPainter(this.fill, this.look);

  final LavkooFill fill;
  final LavkooLook look;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    final field =
        RRect.fromRectAndRadius(box, Radius.circular(size.height / 2));
    final garden = look.garden;
    switch (fill) {
      case LavkooFill.dots:
        _within(canvas, field, garden.sand.withValues(alpha: .16),
            () => _dots(canvas, box, garden.sand));
        _line(canvas, field, garden.sand.withValues(alpha: .5));
      case LavkooFill.hatch:
        _within(canvas, field, garden.sand.withValues(alpha: .22),
            () => _hatch(canvas, box, garden.sand));
        _line(canvas, field, garden.sand.withValues(alpha: .6));
      case LavkooFill.gloss:
        canvas
          ..drawRRect(
              field, Paint()..shader = garden.lampCard.createShader(box))
          ..drawOval(
              Rect.fromLTWH(box.width * .2, box.height * .14, box.width * .34,
                  box.height * .26),
              Paint()..color = const Color(0xB3FFFFFF));
      case LavkooFill.solid:
        canvas.drawRRect(field, Paint()..color = garden.sand);
      case LavkooFill.done:
        canvas.drawRRect(field, Paint()..color = garden.good);
        _check(canvas, box, look.palette.surface);
      case LavkooFill.outline:
        _line(canvas, field, garden.back, width: 1.6);
    }
  }

  void _within(Canvas canvas, RRect field, Color ground, VoidCallback paint) {
    canvas
      ..save()
      ..clipRRect(field)
      ..drawRRect(field, Paint()..color = ground);
    paint();
    canvas.restore();
  }

  void _line(Canvas canvas, RRect field, Color color, {double width = 1}) =>
      canvas.drawRRect(
          field.deflate(width / 2),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..color = color);

  void _dots(Canvas canvas, Rect box, Color color) {
    final dot = Paint()..color = color;
    for (double y = 2.5; y < box.height; y += 3.5) {
      for (double x = 2.5; x < box.width; x += 3.5) {
        canvas.drawCircle(Offset(x, y), .9, dot);
      }
    }
  }

  void _hatch(Canvas canvas, Rect box, Color color) {
    final line = Paint()
      ..color = color
      ..strokeWidth = 1.4;
    for (double x = -box.height; x < box.width; x += 4) {
      canvas.drawLine(Offset(x, box.height), Offset(x + box.height, 0), line);
    }
  }

  void _check(Canvas canvas, Rect box, Color color) {
    final at = box.center;
    final reach = box.height * .22;
    canvas.drawPath(
        Path()
          ..moveTo(at.dx - reach, at.dy)
          ..lineTo(at.dx - reach * .25, at.dy + reach * .75)
          ..lineTo(at.dx + reach, at.dy - reach * .7),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = box.height * .13
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = color);
  }

  @override
  bool shouldRepaint(_FillPainter old) => old.fill != fill || old.look != look;
}
