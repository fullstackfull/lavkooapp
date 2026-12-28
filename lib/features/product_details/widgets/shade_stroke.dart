import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_follow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// A shade as it looks when it is laid on. Another one is drawn over it in one stroke, and one that is chosen meanwhile waits for the
/// end of that stroke.
class ShadeStroke extends StatefulWidget {
  const ShadeStroke(this.colour, {super.key, this.height = 64});

  final Color colour;
  final double height;

  @override
  State<ShadeStroke> createState() => _ShadeStrokeState();
}

class _ShadeStrokeState extends State<ShadeStroke> {
  /// The strokes that lie over each other, the newest last.
  late final List<Color> _strokes = [widget.colour];

  @override
  void didUpdateWidget(ShadeStroke old) {
    super.didUpdateWidget(old);
    if (old.colour != widget.colour) _strokes.add(widget.colour);
  }

  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);
    final startsRight = Directionality.of(context) == TextDirection.rtl;

    return LavkooFollow(
      to: _strokes.length.toDouble(),
      time: motion.moves(MotionFeature.page) ? motion.duration : Duration.zero,
      builder: (context, laid, _) {
        final newest = laid.ceil().clamp(1, _strokes.length);
        return CustomPaint(
          size: Size.fromHeight(widget.height),
          painter: _Brush(
            under: newest > 1 ? _strokes[newest - 2] : null,
            colour: _strokes[newest - 1],
            share: (laid - newest + 1).clamp(0, 1),
            startsRight: startsRight,
          ),
        );
      },
    );
  }
}

class _Brush extends CustomPainter {
  const _Brush({
    required this.under,
    required this.colour,
    required this.share,
    required this.startsRight,
  });

  final Color? under;
  final Color colour;

  /// How much of the way the brush has gone.
  final double share;
  final bool startsRight;

  /// The hairs of the brush from the top to the bottom: where each begins and leaves off on the way, and how much lighter it draws.
  static const List<(double, double, double)> _hairs = [
    (.045, .90, .09),
    (.02, .955, .07),
    (.005, .985, .05),
    (0, 1, .02),
    (.005, .975, 0),
    (.015, .935, -.03),
    (.04, .865, -.07),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (startsRight) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    if (under case final under? when share < 1) _draw(canvas, size, under, 1);
    _draw(canvas, size, colour, share);
  }

  void _draw(Canvas canvas, Size size, Color colour, double share) {
    if (share == 0) return;
    final apart = size.height / (_hairs.length + 1.6);
    final thick = apart * 2.2;
    final way = Rect.fromLTRB(thick / 2, thick * .6, size.width - thick / 2,
        size.height - thick * .6);

    for (final (index, (from, to, light)) in _hairs.indexed) {
      _hair(canvas, way, thick,
          at: index / (_hairs.length - 1),
          from: from,
          to: from + (to - from) * share,
          colour: _lit(colour, light));
    }
    _hair(canvas, way, thick * .34,
        at: .16,
        from: .07,
        to: .07 + .72 * share,
        colour: Colors.white.withValues(alpha: .26),
        blur: 2.5);
    _hair(canvas, way, thick * .3,
        at: .86,
        from: .09,
        to: .09 + .66 * share,
        colour: Colors.black.withValues(alpha: .12),
        blur: 2.5);
  }

  /// One line along the way, [at] so much of its height. It is bent a little, as a hand draws.
  void _hair(Canvas canvas, Rect way, double thick,
      {required double at,
      required double from,
      required double to,
      required Color colour,
      double blur = 0}) {
    final height = way.top + way.height * at;
    final begins = way.left + way.width * from;
    final ends = way.left + way.width * to;
    canvas.drawPath(
        Path()
          ..moveTo(begins, height)
          ..quadraticBezierTo((begins + ends) / 2, height - way.height * .09,
              ends, height + way.height * .05),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = thick
          ..maskFilter =
              blur == 0 ? null : MaskFilter.blur(BlurStyle.normal, blur)
          ..color = colour);
  }

  static Color _lit(Color colour, double light) =>
      Color.lerp(colour, light > 0 ? Colors.white : Colors.black, light.abs())!;

  @override
  bool shouldRepaint(_Brush old) =>
      old.under != under ||
      old.colour != colour ||
      old.share != share ||
      old.startsRight != startsRight;
}
