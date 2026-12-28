import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// How far something has come towards what is asked of it: what is there is lit, what is not
/// travelled yet is dots, and a small knob rides where the two meet.
///
/// The bar of free delivery with its van is one of these. It moves to a new place and never on its
/// own, and what it means is said in words beside it.
class LavkooGoalBar extends StatelessWidget {
  const LavkooGoalBar({
    super.key,
    required this.reached,
    this.icon = Icons.local_shipping_outlined,
    this.label,
    this.height = 40,
  });

  /// From nothing to all of it.
  final double reached;
  final IconData icon;

  /// What a screen reader hears.
  final String? label;
  final double height;

  static const Duration _time = Duration(milliseconds: 620);
  static const double _air = 4;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final garden = look.garden;
    final share = reached.clamp(0.0, 1.0);
    final knob = height * 1.02;
    final colours = share == 1
        ? [garden.goodBright, garden.good]
        : garden.lampCard.colors.reversed.toList();

    return Semantics(
      label: label,
      value: '${(share * 100).round()}%',
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, box) => TweenAnimationBuilder<double>(
            tween: Tween(end: share),
            duration:
                LavkooMotion.of(context).distance > 0 ? _time : Duration.zero,
            curve: Curves.easeInOutCubic,
            builder: (context, at, _) {
              final lit = knob + (box.maxWidth - _air * 2 - knob) * at;
              return CustomPaint(
                painter: _WayPainter(
                    dots: garden.rest, line: garden.strongLine, from: lit),
                child: Stack(children: [
                  PositionedDirectional(
                    start: _air,
                    top: _air,
                    bottom: _air,
                    width: lit,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(height),
                        gradient: LinearGradient(
                          begin: AlignmentDirectional.centerStart,
                          end: AlignmentDirectional.centerEnd,
                          colors: colours,
                        ),
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    start: _air + lit - knob,
                    top: _air,
                    bottom: _air,
                    width: knob,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: look.palette.surface,
                        borderRadius: BorderRadius.circular(height),
                        border: Border.all(
                            color: share == 1 ? garden.good : garden.sand,
                            width: 1.4),
                      ),
                      child: Icon(share == 1 ? Icons.check_rounded : icon,
                          size: height * .44,
                          color: share == 1 ? garden.good : garden.sand),
                    ),
                  ),
                ]),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// The way that is left, in dots.
class _WayPainter extends CustomPainter {
  const _WayPainter(
      {required this.dots, required this.line, required this.from});

  final Color dots;
  final Color line;
  final double from;

  @override
  void paint(Canvas canvas, Size size) {
    final whole = RRect.fromRectAndRadius(
        Offset.zero & size, Radius.circular(size.height));
    canvas.drawRRect(
        whole.deflate(.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..color = line);
    final dot = Paint()..color = dots;
    for (double x = 14; x < size.width - 10; x += 9) {
      canvas.drawCircle(Offset(x, size.height / 2), 1.1, dot);
    }
  }

  @override
  bool shouldRepaint(_WayPainter old) =>
      old.dots != dots || old.line != line || old.from != from;
}

/// The same way drawn round something small, as a thin ring that closes: the bag at the foot of the
/// screen wears it on its way to free delivery.
class LavkooGoalRing extends StatelessWidget {
  const LavkooGoalRing(
      {super.key, required this.reached, required this.size, this.child});

  /// From nothing to all of it.
  final double reached;
  final double size;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final garden = LavkooLook.of(context).garden;
    final share = reached.clamp(0.0, 1.0);

    return TweenAnimationBuilder<double>(
      tween: Tween(end: share),
      duration: LavkooMotion.of(context).distance > 0
          ? LavkooGoalBar._time
          : Duration.zero,
      curve: Curves.easeInOutCubic,
      builder: (context, at, child) => CustomPaint(
        painter: _RingPainter(
          at: at,
          lit: share == 1 ? garden.good : garden.sand,
          dots: garden.strongLine,
        ),
        child: child,
      ),
      child: SizedBox.square(dimension: size, child: Center(child: child)),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.at, required this.lit, required this.dots});

  final double at;
  final Color lit;
  final Color dots;

  static const double _line = 2.4;
  static const int _marks = 18;

  @override
  void paint(Canvas canvas, Size size) {
    final ring = (Offset.zero & size).deflate(_line / 2);
    final radius = ring.width / 2;
    final dot = Paint()..color = dots;
    for (var mark = 0; mark < _marks; mark++) {
      final share = mark / _marks;
      if (share <= at) continue;
      canvas.drawCircle(
          ring.center + Offset.fromDirection(_angleOf(share), radius), 1, dot);
    }
    canvas.drawArc(
        ring,
        _angleOf(0),
        math.pi * 2 * at,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = _line
          ..color = lit);
  }

  /// It begins at the top, as a clock does.
  static double _angleOf(double share) => math.pi * 2 * share - math.pi / 2;

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.at != at || old.lit != lit || old.dots != dots;
}
