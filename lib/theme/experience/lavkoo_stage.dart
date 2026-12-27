import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// The stage of a screen: night in both lights, with one lamp above it. The one thing that leads
/// the screen stands on it, and there is one stage to a screen.
class LavkooStage extends StatelessWidget {
  const LavkooStage({
    super.key,
    required this.child,
    this.light,
    this.backdrop,
    this.outline,
    this.padding = const EdgeInsets.all(22),
    this.margin = EdgeInsets.zero,
    this.onTap,
    this.label,
  });

  final Widget child;

  /// Where its lamp hangs; null is a stage without one.
  final StageLight? light;

  /// What stands behind [child] and in front of the night, such as a photograph.
  final Widget? backdrop;

  /// The theme's own stage where nothing is said.
  final PaneOutline? outline;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final VoidCallback? onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final shape = outline ?? RoundOutline(look.stageCorners);
    final decoration =
        PaneDecoration.of(look, kind: PaneKind.stage, outline: shape);
    final stage = Container(
      decoration: decoration,
      clipBehavior: Clip.antiAlias,
      child: LavkooNight(
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            if (backdrop case final backdrop?) Positioned.fill(child: backdrop),
            if (light case final light?)
              Positioned.fill(child: LavkooStageLight(light: light)),
            Padding(padding: padding, child: child),
          ],
        ),
      ),
    );

    return Padding(
      padding: margin,
      child: onTap == null
          ? stage
          : LavkooPress(
              onTap: onTap, outline: shape, label: label, child: stage),
    );
  }
}

/// Where the lamp of a stage hangs and where its light falls.
@immutable
class StageLight {
  const StageLight({
    this.at = .5,
    this.floor = .82,
    this.spread = .72,
    this.strength = 1,
  });

  /// From the start of the stage, as a part of its width.
  final double at;

  /// How far down the light reaches, as a part of the height.
  final double floor;

  /// How wide its pool is, as a part of the width.
  final double spread;
  final double strength;

  @override
  bool operator ==(Object other) =>
      other is StageLight &&
      other.at == at &&
      other.floor == floor &&
      other.spread == spread &&
      other.strength == strength;

  @override
  int get hashCode => Object.hash(at, floor, spread, strength);
}

/// The light of one lamp, to lay over anything: a cone from above and a pool where it lands.
class LavkooStageLight extends StatelessWidget {
  const LavkooStageLight({super.key, required this.light});

  final StageLight light;

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _LightPainter(
              light,
              direction: Directionality.of(context),
              colour: LavkooLook.of(context).night.garden.sandBright,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      );
}

class _LightPainter extends CustomPainter {
  const _LightPainter(this.light,
      {required this.direction, required this.colour});

  final StageLight light;
  final TextDirection direction;
  final Color colour;

  /// A soft edge without a blur: thin cones, one within the other.
  static const int _cones = 7;

  @override
  void paint(Canvas canvas, Size size) {
    final x =
        size.width * (direction == TextDirection.ltr ? light.at : 1 - light.at);
    final foot = size.height * light.floor;
    final half = size.width * light.spread / 2;
    final beam = Rect.fromLTRB(x - half, 0, x + half, foot);
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          colour.withValues(alpha: .105 * light.strength),
          colour.withValues(alpha: .045 * light.strength),
          colour.withValues(alpha: 0),
        ],
        stops: const [0, .55, 1],
      ).createShader(beam);

    for (int cone = 1; cone <= _cones; cone++) {
      final share = cone / _cones;
      final neck = size.width * (.008 + .03 * share);
      canvas.drawPath(
        Path()
          ..moveTo(x - neck, 0)
          ..lineTo(x + neck, 0)
          ..lineTo(x + half * share, foot)
          ..lineTo(x - half * share, foot)
          ..close(),
        paint,
      );
    }

    final pool = Rect.fromCenter(
        center: Offset(x, foot),
        width: half * 2.1,
        height: math.min(size.height * .24, half * .62));
    canvas.drawOval(
      pool,
      Paint()
        ..shader = RadialGradient(
          radius: .5,
          colors: [
            colour.withValues(alpha: .30 * light.strength),
            colour.withValues(alpha: .10 * light.strength),
            colour.withValues(alpha: 0),
          ],
          stops: const [0, .5, 1],
          transform: _Flat(pool),
        ).createShader(pool),
    );
  }

  @override
  bool shouldRepaint(_LightPainter old) =>
      old.light != light || old.direction != direction || old.colour != colour;
}

/// A round field of light laid flat on the floor.
class _Flat extends GradientTransform {
  const _Flat(this.pool);

  final Rect pool;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final wide = pool.width / pool.shortestSide;
    return Matrix4.identity()
      ..translateByDouble(pool.center.dx, pool.center.dy, 0, 1)
      ..scaleByDouble(wide, 1, 1, 1)
      ..translateByDouble(-pool.center.dx, -pool.center.dy, 0, 1);
  }
}

/// What a banner without a picture stands on: an arch in the garden wall, a branch, a plinth under
/// a lamp, and one of LAVKOO's own objects. It says nothing the merchant did not say.
///
/// Two such banners on one page are two places of the garden: [seed] chooses among them, and is
/// whatever tells one banner from another.
class LavkooDrawnStage extends StatelessWidget {
  const LavkooDrawnStage({super.key, required this.seed});

  final int seed;

  static const List<_Place> _places = [
    _Place(at: .27, arch: .46, scene: LavkooScene.rings, branch: .02),
    _Place(at: .30, arch: .40, scene: LavkooScene.bagFull, branch: .58),
    _Place(at: .24, arch: .52, scene: LavkooScene.bottleFull, branch: .5),
  ];

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context).night;
    final place = _places[seed.abs() % _places.length];
    final direction = Directionality.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(gradient: PaneDecoration.stageOf(look)),
      child: LayoutBuilder(builder: (context, box) {
        final object = math.min(box.maxHeight * .46, box.maxWidth * .34);
        // The object stands at the far side from where the words begin.
        final x = box.maxWidth *
            (direction == TextDirection.ltr ? 1 - place.at : place.at);
        final floor = box.maxHeight * _Place.floor;

        return Stack(clipBehavior: Clip.hardEdge, children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _PlacePainter(place, x: x, look: look),
              ),
            ),
          ),
          Positioned.fill(
            child: LavkooStageLight(
              light: StageLight(
                  at: 1 - place.at, floor: _Place.floor, spread: .62),
            ),
          ),
          Positioned(
            left: x - object / 2,
            top: floor - object * .97,
            width: object,
            height: object,
            child: LavkooStill(place.scene, size: object),
          ),
        ]);
      }),
    );
  }
}

/// One place of the garden wall.
class _Place {
  const _Place({
    required this.at,
    required this.arch,
    required this.scene,
    required this.branch,
  });

  /// Where the object stands, from the side its banner's words end at.
  final double at;

  /// How wide the arch behind it is.
  final double arch;
  final LavkooScene scene;

  /// Where the branch grows from, from the same side.
  final double branch;

  static const double floor = .8;
}

class _PlacePainter extends CustomPainter {
  const _PlacePainter(this.place, {required this.x, required this.look});

  final _Place place;
  final double x;
  final LavkooLook look;

  static const List<(double, double, double, double)> _leaves = [
    (44, 214, -8, 1), (38, 222, -122, .9), (66, 172, -14, 1.12), //
    (60, 180, -128, 1.04), (91, 131, -20, 1.14), (85, 138, -134, 1.08),
    (117, 94, -26, 1.06), (111, 101, -140, 1), (144, 60, -32, .92),
    (138, 66, -146, .88), (174, 24, -62, .86),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final garden = look.garden;
    final floor = size.height * _Place.floor;
    final arch = Rect.fromCenter(
        center: Offset(x, floor - size.height * .33),
        width: math.min(size.width * place.arch, size.height * .72),
        height: size.height * .66);
    final wall = const NicheOutline(foot: 0).pathOf(arch, TextDirection.ltr);
    canvas
      ..drawPath(
          wall,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                garden.good.withValues(alpha: .20),
                garden.good.withValues(alpha: .05),
              ],
            ).createShader(arch))
      ..drawPath(
          wall,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = garden.strongLine)
      ..drawRect(
          Rect.fromLTRB(0, floor, size.width, size.height),
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                garden.good.withValues(alpha: .10),
                garden.good.withValues(alpha: 0),
              ],
            ).createShader(Rect.fromLTRB(0, floor, size.width, size.height)));
    _paintBranch(canvas, size, floor);
    _paintPlinth(canvas, size, floor);
  }

  void _paintBranch(Canvas canvas, Size size, double floor) {
    final tall = size.height * .8;
    final isMirrored = place.branch > .3;
    canvas
      ..save()
      ..translate(x + (isMirrored ? -1 : 1) * tall * .16, floor - tall)
      ..scale((isMirrored ? -1 : 1) * tall / 260, tall / 260);
    final leaf = Paint()..color = look.garden.good.withValues(alpha: .26);
    canvas.drawPath(
        Path()
          ..moveTo(22, 256)
          ..cubicTo(52, 190, 92, 120, 176, 22),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = leaf.color);
    for (final (dx, dy, turn, scale) in _leaves) {
      canvas
        ..save()
        ..translate(dx, dy)
        ..rotate(turn * math.pi / 180)
        ..scale(scale)
        ..drawPath(
            Path()
              ..cubicTo(9, -13, 27, -17, 44, -10)
              ..cubicTo(33, 5, 14, 9, 0, 0),
            leaf)
        ..restore();
    }
    canvas.restore();
  }

  void _paintPlinth(Canvas canvas, Size size, double floor) {
    final wide = math.min(size.width * .46, size.height * .82);
    final top = Rect.fromCenter(
        center: Offset(x, floor), width: wide, height: wide * .16);
    final deep = size.height * .07;
    final surface = look.palette.surfaceAlt;
    canvas
      ..drawPath(
          Path()
            ..moveTo(top.left, top.center.dy)
            ..lineTo(top.left, top.center.dy + deep)
            ..arcToPoint(Offset(top.right, top.center.dy + deep),
                radius: Radius.elliptical(top.width / 2, top.height / 2),
                clockwise: false)
            ..lineTo(top.right, top.center.dy)
            ..close(),
          Paint()
            ..shader = LinearGradient(colors: [
              Color.lerp(surface, look.palette.background, .5)!,
              surface,
              Color.lerp(surface, look.palette.background, .6)!,
            ]).createShader(top))
      ..drawOval(
          top, Paint()..color = Color.lerp(surface, look.garden.good, .16)!)
      ..drawOval(
          top.deflate(.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..color = look.garden.edgeLit.withValues(alpha: .34));
  }

  @override
  bool shouldRepaint(_PlacePainter old) =>
      old.place != place || old.x != x || old.look != look;
}
