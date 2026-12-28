import 'dart:math' as math;
import 'dart:ui' show VertexMode, Vertices;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_press.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';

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

  /// The beam is a net of points, brightest along its middle and under the lamp. The colours
  /// between them are the engine's work, so it is soft without a blur.
  static const int _across = 14;
  static const int _down = 10;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final x =
        size.width * (direction == TextDirection.ltr ? light.at : 1 - light.at);
    final foot = size.height * light.floor;
    final half = size.width * light.spread / 2;
    final neck = size.width * .05;

    final points = <Offset>[];
    final colours = <Color>[];
    for (int row = 0; row <= _down; row++) {
      final way = row / _down;
      final reach = neck + (half - neck) * way;
      for (int column = 0; column <= _across; column++) {
        final side = column / _across * 2 - 1;
        final middle = math.cos(side * math.pi / 2);
        points.add(Offset(x + reach * side, foot * way));
        colours.add(colour.withValues(
            alpha: .46 *
                light.strength *
                middle *
                middle *
                math.pow(1 - way * .86, 1.7)));
      }
    }
    final corners = <int>[];
    for (int row = 0; row < _down; row++) {
      for (int column = 0; column < _across; column++) {
        final at = row * (_across + 1) + column;
        final under = at + _across + 1;
        corners.addAll([at, at + 1, under, at + 1, under + 1, under]);
      }
    }
    canvas.drawVertices(
      Vertices(VertexMode.triangles, points, colors: colours, indices: corners),
      BlendMode.dst,
      Paint(),
    );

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

/// Tells one banner from another by what is written about it, the same way each time the page opens.
int seedOf(String said) =>
    said.codeUnits.fold(7, (seed, letter) => (seed * 31 + letter) & 0x3fffffff);

/// What a banner without a picture stands on: an arch in the garden wall, a branch, a plinth under
/// a lamp, and in the light a photograph of what the banner leads to or one of LAVKOO's own objects,
/// which fit any words. It says nothing the merchant did not say.
///
/// Two such banners on one page are two places of the garden: [seed] chooses among them, and is
/// whatever tells one banner from another.
class LavkooDrawnStage extends StatelessWidget {
  const LavkooDrawnStage(
      {super.key, required this.seed, this.under = 0, this.photograph});

  final int seed;

  /// Stands in the arch in place of an object.
  final Widget? photograph;

  /// How much of its head lies under something else, such as the header of the page.
  final double under;

  /// Whether the words stand under the object, in [free] of the head: else they stand beside it, in
  /// the [wordsBeside] of the width at the start of the page.
  static bool isTall(Size free) => free.height > free.width * .8;
  static const double wordsBeside = .58;

  static const List<_Place> _places = [
    _Place(at: .3, scene: LavkooScene.bagFull, branch: -1),
    _Place(at: .31, scene: LavkooScene.rings, branch: 1),
    _Place(at: .3, scene: LavkooScene.gift, branch: 1),
  ];

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context).night;
    final place = _places[seed.abs() % _places.length];
    final direction = Directionality.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(gradient: PaneDecoration.stageOf(look)),
      child: LayoutBuilder(builder: (context, box) {
        final size = box.biggest;
        final free = size.height - under;
        final isTall = LavkooDrawnStage.isTall(Size(size.width, free));
        final at = isTall ? .44 : place.at;
        final floor = isTall ? under + free * .56 : size.height * .83;
        final object = isTall
            ? math.min(free * .5, size.width * .56)
            : math.min(size.height * .62, size.width * .4);
        // On the far side from where the words begin.
        final x = size.width * (direction == TextDirection.ltr ? 1 - at : at);

        return Stack(clipBehavior: Clip.hardEdge, children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _PlacePainter(
                  isBranchBehind: place.branch < 0,
                  x: x,
                  floor: floor,
                  object: object,
                  look: look,
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: LavkooStageLight(
              light: StageLight(
                at: 1 - at,
                floor: floor / size.height,
                spread: math.min(1, object * 1.9 / size.width),
              ),
            ),
          ),
          if (photograph case final photograph?)
            Positioned.fromRect(
              rect: _PlacePainter.archOf(x: x, floor: floor, object: object),
              child: LavkooWindow(
                  outline: const NicheOutline(foot: 0), child: photograph),
            )
          else
            Positioned(
              left: x - object / 2,
              top: floor - object * .95,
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
  const _Place({required this.at, required this.scene, required this.branch});

  /// Where the object stands, from the side its banner's words end at.
  final double at;
  final LavkooScene scene;

  /// The side of the arch the branch grows on: before it or, where negative, behind it.
  final double branch;
}

class _PlacePainter extends CustomPainter {
  const _PlacePainter({
    required this.isBranchBehind,
    required this.x,
    required this.floor,
    required this.object,
    required this.look,
  });

  final bool isBranchBehind;
  final double x;
  final double floor;
  final double object;
  final LavkooLook look;

  static const List<(double, double, double, double)> _leaves = [
    (44, 214, -8, 1), (38, 222, -122, .9), (66, 172, -14, 1.12), //
    (60, 180, -128, 1.04), (91, 131, -20, 1.14), (85, 138, -134, 1.08),
    (117, 94, -26, 1.06), (111, 101, -140, 1), (144, 60, -32, .92),
    (138, 66, -146, .88), (174, 24, -62, .86),
  ];

  static Rect archOf(
      {required double x, required double floor, required double object}) {
    final wide = object * 1.32;
    return Rect.fromLTRB(
        x - wide / 2, floor - object * 1.5, x + wide / 2, floor);
  }

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final garden = look.garden;
    final arch = archOf(x: x, floor: floor, object: object);
    final wall = const NicheOutline(foot: 0).pathOf(arch, TextDirection.ltr);

    _paintBranch(canvas, arch, isBehind: true);
    canvas
      ..drawPath(
          wall,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.lerp(look.palette.surface, garden.good, .30)!,
                Color.lerp(look.palette.surface, garden.good, .12)!,
              ],
            ).createShader(arch))
      ..drawPath(
          wall,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                garden.edgeLit.withValues(alpha: .55),
                garden.edgeLit.withValues(alpha: .06),
              ],
            ).createShader(arch));
    final ground = Rect.fromLTRB(0, floor, size.width, size.height);
    canvas.drawRect(
        ground,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              garden.good.withValues(alpha: .13),
              garden.good.withValues(alpha: 0),
            ],
          ).createShader(ground));
    _paintBranch(canvas, arch, isBehind: false);
    _paintPlinth(canvas);
  }

  void _paintBranch(Canvas canvas, Rect arch, {required bool isBehind}) {
    if (isBehind != isBranchBehind) return;
    final tall = arch.height * (isBehind ? 1.2 : 1.05);
    canvas
      ..save()
      ..translate(isBehind ? arch.left + arch.width * .34 : arch.right,
          floor - tall * .98)
      ..scale((isBehind ? -1 : 1) * tall / 260, tall / 260);
    final leaf = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [
          Color.lerp(look.palette.surface, look.garden.good, .52)!,
          Color.lerp(look.palette.surface, look.garden.good, .2)!,
        ],
      ).createShader(const Rect.fromLTRB(0, 0, 200, 260));
    canvas.drawPath(
        Path()
          ..moveTo(22, 256)
          ..cubicTo(52, 190, 92, 120, 176, 22),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..shader = leaf.shader);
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

  void _paintPlinth(Canvas canvas) {
    final wide = object * 1.5;
    final top = Rect.fromCenter(
        center: Offset(x, floor), width: wide, height: wide * .17);
    final deep = object * .17;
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
              Color.lerp(surface, look.garden.good, .1)!,
              Color.lerp(surface, look.palette.background, .6)!,
            ]).createShader(top))
      ..drawOval(
          top, Paint()..color = Color.lerp(surface, look.garden.good, .22)!)
      ..drawOval(
          top.deflate(.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..color = look.garden.edgeLit.withValues(alpha: .4));
  }

  @override
  bool shouldRepaint(_PlacePainter old) =>
      old.isBranchBehind != isBranchBehind ||
      old.x != x ||
      old.floor != floor ||
      old.object != object ||
      old.look != look;
}
