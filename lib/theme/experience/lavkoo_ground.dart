import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/garden_colors.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// The ground a page stands on: the garden from its sky to its foot, with one field of light from
/// the lamp above and one from the leaves below.
///
/// It is drawn once and lies still; what the page holds scrolls over it.
class LavkooGround extends StatelessWidget {
  const LavkooGround({super.key, required this.child, this.look});

  final Widget child;

  /// The look it is drawn in; null is the page's own.
  final LavkooLook? look;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.passthrough,
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(
                painter: GroundPainter(
                  (look ?? LavkooLook.of(context)).garden,
                  screen: MediaQuery.sizeOf(context),
                ),
              ),
            ),
          ),
          child,
        ],
      );
}

/// Keeps [child] above the phone's own bar at the bottom of the screen and lets the ground go on
/// beneath that bar, so that no page ends in a strip of another colour.
class LavkooSafeGround extends StatelessWidget {
  const LavkooSafeGround({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: LavkooLook.of(context).palette.background,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: MediaQuery.paddingOf(context).bottom,
              child: const RepaintBoundary(
                child: LavkooGroundPatch(isAtTheFoot: true, softEdge: 0),
              ),
            ),
            SafeArea(top: false, child: child),
          ],
        ),
      );
}

/// The piece of the page's ground that lies behind a bar held at the top of the screen or at its
/// foot, so that what scrolls under the bar goes out in the ground and not behind a plate. Its edge
/// towards the page is soft.
class LavkooGroundPatch extends StatelessWidget {
  const LavkooGroundPatch({
    super.key,
    this.strength = 1,
    this.softEdge = softness,
    this.isAtTheFoot = false,
  });

  static const double softness = 18;

  /// Nothing at the top of the page, everything once the page runs beneath the bar.
  final double strength;
  final double softEdge;
  final bool isAtTheFoot;

  @override
  Widget build(BuildContext context) => strength == 0
      ? const SizedBox.expand()
      : IgnorePointer(
          child: Opacity(
            opacity: strength,
            child: Builder(
              builder: (place) => CustomPaint(
                painter: _PatchPainter(
                  LavkooLook.of(context).garden,
                  screen: MediaQuery.sizeOf(context),
                  softEdge: softEdge,
                  isAtTheFoot: isAtTheFoot,
                  top: () => _topOf(place),
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        );

  static double _topOf(BuildContext place) =>
      (place.findRenderObject()! as RenderBox).localToGlobal(Offset.zero).dy;
}

@visibleForTesting
class GroundPainter extends CustomPainter {
  const GroundPainter(this.garden, {required this.screen});

  final GardenColors garden;

  /// The ground is as high as the screen, also where its page ends above a keyboard or the phone's
  /// own bar: so it lies still and goes on beneath them.
  final Size screen;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    _paintGround(
        canvas, Size(size.width, math.max(size.height, screen.height)), garden);
  }

  @override
  bool shouldRepaint(GroundPainter old) =>
      old.garden != garden || old.screen != screen;
}

class _PatchPainter extends CustomPainter {
  const _PatchPainter(
    this.garden, {
    required this.screen,
    required this.softEdge,
    required this.isAtTheFoot,
    required this.top,
  });

  final GardenColors garden;
  final Size screen;
  final double softEdge;
  final bool isAtTheFoot;

  /// How far down the screen the patch begins, known once it is laid out.
  final ValueGetter<double> top;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final whole = Offset.zero & size;
    canvas
      ..saveLayer(whole, Paint())
      ..save()
      ..clipRect(whole)
      ..translate(0, -top());
    _paintGround(canvas, screen, garden);
    canvas
      ..restore()
      ..drawRect(
          whole,
          Paint()
            ..blendMode = BlendMode.dstIn
            ..shader = LinearGradient(
              begin: isAtTheFoot ? Alignment.topCenter : Alignment.bottomCenter,
              end: isAtTheFoot ? Alignment.bottomCenter : Alignment.topCenter,
              colors: const [Color(0x00FFFFFF), Color(0xFFFFFFFF)],
              stops: [0, (softEdge / size.height).clamp(0.0, 1.0)],
            ).createShader(whole))
      ..restore();
  }

  @override
  bool shouldRepaint(_PatchPainter old) =>
      old.garden != garden ||
      old.screen != screen ||
      old.softEdge != softEdge ||
      old.isAtTheFoot != isAtTheFoot;
}

const double _middle = .46;

void _paintGround(Canvas canvas, Size size, GardenColors garden) {
  final page = Offset.zero & size;
  canvas.drawRect(
    page,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: garden.ground,
        stops: const [0, _middle, 1],
      ).createShader(page),
  );
  _paintLight(canvas, page, garden.lightAbove,
      centre: const Alignment(-.5, -1.12), reach: 1);
  _paintLight(canvas, page, garden.lightBelow,
      centre: const Alignment(.9, 1.06), reach: 1.05);
}

/// [reach] is measured in the width of the page.
void _paintLight(Canvas canvas, Rect page, Color light,
    {required Alignment centre, required double reach}) {
  canvas.drawRect(
    page,
    Paint()
      ..shader = RadialGradient(
        center: centre,
        radius: reach * page.width / page.shortestSide,
        colors: [
          light,
          light.withValues(alpha: light.a * .42),
          light.withValues(alpha: 0),
        ],
        stops: const [0, .45, 1],
      ).createShader(page),
  );
}
