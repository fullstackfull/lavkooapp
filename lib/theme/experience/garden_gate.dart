import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/garden_colors.dart';
import 'package:syriapharmacy/theme/experience/garden_glow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_follow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// The gate of the garden, which a customer passes on the way to the account. It opens as far as what it asks for is written.
class GardenGate extends StatelessWidget {
  const GardenGate(
      {super.key, this.opening = 0, this.object, this.high = height});

  /// From shut (0) to wide open (1).
  final double opening;

  /// What stands before the gate and says what the page is about.
  final LavkooScene? object;

  /// How high the picture is drawn; all of it grows with this.
  final double high;

  static const double height = 214;
  static const double _objectSize = 128;

  @override
  Widget build(BuildContext context) {
    final motion = LavkooMotion.of(context);

    return SizedBox(
      height: high,
      child: Stack(fit: StackFit.expand, children: [
        RepaintBoundary(
          child: LavkooFollow(
            to: opening,
            time: motion.distance > 0 ? motion.duration * 1.8 : Duration.zero,
            builder: (context, at, _) => CustomPaint(
                painter: _GatePainter(
                    math.max(0, at), LavkooLook.of(context).night.garden)),
          ),
        ),
        if (object case final object?)
          Align(
            alignment: const AlignmentDirectional(.74, 1),
            child: LavkooStill(object,
                size: _objectSize * high / height, hasHalo: false),
          ),
      ]),
    );
  }
}

class _GatePainter extends CustomPainter {
  const _GatePainter(this.opening, this.garden);

  final double opening;
  final GardenColors garden;

  static const double _half = 60;
  static const double _high = 172;

  /// How much lies before the gate.
  static const double _ground = 36;

  /// Of a leaf that stands wide open.
  static const double _widest = 1.18;

  Color get _dark => Color.lerp(garden.lampInk, Colors.black, .55)!;

  double get _light => (.34 + .66 * opening).clamp(0.0, 1.0);

  Paint _metal(double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..color = garden.sand;

  @override
  void paint(Canvas canvas, Size room) {
    final scale = room.height / GardenGate.height;
    final size = room / scale;
    canvas.scale(scale);
    final foot = Offset(size.width / 2, size.height - _ground);
    _hills(canvas, size, foot.dy);
    paintGardenGlow(canvas, foot.translate(0, -_high * .45), 188, _light * .8,
        garden.sandBright);
    _lightOnTheGround(canvas, foot, size);
    _hedge(canvas, size, foot.dy);
    _house(canvas, foot);
    _leaf(canvas, foot, isOnTheLeft: true);
    _leaf(canvas, foot, isOnTheLeft: false);
  }

  /// Of what lies on the ground, which goes out softly toward the foot of the picture.
  Paint _onTheGround(Size size, Color color) => Paint()
    ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color, color.withValues(alpha: 0)])
        .createShader(
            Rect.fromLTRB(0, size.height - _ground, size.width, size.height));

  void _hills(Canvas canvas, Size size, double ground) {
    void hill(double alpha, double from, double top, double to) =>
        canvas.drawPath(
            Path()
              ..moveTo(0, from)
              ..cubicTo(size.width * .3, top, size.width * .62, top + 10,
                  size.width, to)
              ..lineTo(size.width, size.height)
              ..lineTo(0, size.height)
              ..close(),
            _onTheGround(size, _dark.withValues(alpha: alpha)));

    hill(.24, ground - 88, ground - 142, ground - 104);
    hill(.3, ground - 34, ground - 66, ground - 48);
  }

  /// The green on both sides, a row of round heads that the light touches from the middle.
  void _hedge(Canvas canvas, Size size, double ground) {
    const heads = <(double, double)>[(84, 25), (122, 34), (166, 28), (206, 38)];
    for (final side in const [-1.0, 1.0]) {
      for (final (away, radius) in heads) {
        final at = Offset(size.width / 2 + side * away, ground - radius * .5);
        canvas
          ..drawCircle(at, radius, Paint()..color = _dark)
          ..drawArc(
              Rect.fromCircle(center: at, radius: radius - .8),
              side < 0 ? -math.pi * .5 : -math.pi,
              math.pi * .5,
              false,
              _metal(1.4)
                ..color = garden.sandBright
                    .withValues(alpha: _light * .55 * (1 - away / 260)));
      }
    }
    canvas.drawRect(Rect.fromLTRB(0, ground, size.width, size.height),
        _onTheGround(size, _dark.withValues(alpha: .5)));
  }

  Path _arch(Offset foot, double half, double high) => Path()
    ..addRRect(RRect.fromRectAndCorners(
        Rect.fromLTRB(foot.dx - half, foot.dy - high, foot.dx + half, foot.dy),
        topLeft: Radius.circular(half),
        topRight: Radius.circular(half)));

  /// The way through the wall, with the light of the garden in it.
  void _house(Canvas canvas, Offset foot) {
    final inside = _arch(foot, _half, _high);
    canvas
      ..drawPath(_arch(foot, _half + 12, _high + 12), Paint()..color = _dark)
      ..drawPath(_arch(foot, _half + 12, _high + 12), _metal(1.6))
      ..drawPath(
          inside,
          Paint()
            ..shader = LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color.lerp(_dark, garden.sand, _light)!,
                  Color.lerp(_dark, garden.sandBright, _light)!,
                ]).createShader(inside.getBounds()));
  }

  void _lightOnTheGround(Canvas canvas, Offset foot, Size size) {
    final reach = 14 + 74 * opening;
    canvas.drawPath(
        Path()
          ..moveTo(foot.dx - _half, foot.dy)
          ..lineTo(foot.dx + _half, foot.dy)
          ..lineTo(foot.dx + _half + reach, size.height)
          ..lineTo(foot.dx - _half - reach, size.height)
          ..close(),
        _onTheGround(
            size, garden.sandBright.withValues(alpha: .1 + .3 * _light)));
  }

  void _leaf(Canvas canvas, Offset foot, {required bool isOnTheLeft}) {
    canvas
      ..save()
      ..translate(foot.dx + (isOnTheLeft ? -_half : _half), foot.dy);
    if (!isOnTheLeft) canvas.scale(-1, 1);
    canvas.transform((Matrix4.identity()
          ..setEntry(3, 2, .0024)
          ..rotateY(-_widest * opening))
        .storage);

    double topAt(double x) =>
        -(_high - _half) -
        math.sqrt(math.max(0, _half * _half - (_half - x) * (_half - x)));
    const rail = -_high * .3;
    final leaf = Path()
      ..moveTo(0, 0)
      ..lineTo(_half, 0)
      ..lineTo(_half, -_high)
      ..arcToPoint(const Offset(0, -(_high - _half)),
          radius: const Radius.circular(_half), clockwise: false)
      ..close();
    canvas
      ..drawPath(leaf, Paint()..color = _dark.withValues(alpha: .42))
      ..drawRect(const Rect.fromLTRB(0, rail, _half, 0),
          Paint()..color = _dark.withValues(alpha: .9));
    for (final share in const [.25, .5, .75]) {
      final x = _half * share;
      canvas.drawLine(Offset(x, rail), Offset(x, topAt(x)), _metal(1.8));
    }
    canvas
      ..drawLine(const Offset(0, rail), const Offset(_half, rail), _metal(1.8))
      ..drawPath(leaf, _metal(2.4))
      ..drawCircle(const Offset(_half - 9, rail - 16), 5, _metal(2.2))
      ..restore();
  }

  @override
  bool shouldRepaint(_GatePainter old) =>
      old.opening != opening || old.garden != garden;
}
