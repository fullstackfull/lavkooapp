import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/garden_glow.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// Arched windows in a wall at night, each with one of LAVKOO's objects. The nearer a window stands to the middle, the more light is in it.
class ThreeWindows extends StatelessWidget {
  const ThreeWindows(
      {super.key,
      required this.wall,
      required this.objects,
      required this.onPage});

  /// Moves with [share] of the room to a window.
  final PageController wall;
  final List<LavkooScene> objects;
  final ValueChanged<int> onPage;

  /// How much of the room one window takes, so that the next one is seen beside it.
  static const double share = .74;

  double get _at => wall.hasClients && wall.position.haveDimensions
      ? wall.page ?? 0
      : wall.initialPage.toDouble();

  @override
  Widget build(BuildContext context) => PageView.builder(
        controller: wall,
        itemCount: objects.length,
        onPageChanged: onPage,
        itemBuilder: (context, index) => ListenableBuilder(
          listenable: wall,
          builder: (context, object) => _Window(
              light: math.max(0, 1 - (_at - index).abs()), child: object!),
          child: LavkooStill(objects[index], size: 220, hasHalo: false),
        ),
      );
}

class _Window extends StatelessWidget {
  const _Window({required this.light, required this.child});

  /// From none (0) to all of it (1).
  final double light;
  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9),
        child: Transform.scale(
          scale: .9 + .1 * light,
          alignment: Alignment.bottomCenter,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _WindowPainter(
                  light: light,
                  night: LavkooLook.of(context).night,
                  direction: Directionality.of(context)),
              child: Opacity(
                opacity: .35 + .65 * light,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 56, 20, 34),
                  child: FittedBox(
                      alignment: Alignment.bottomCenter, child: child),
                ),
              ),
            ),
          ),
        ),
      );
}

class _WindowPainter extends CustomPainter {
  const _WindowPainter(
      {required this.light, required this.night, required this.direction});

  final double light;
  final LavkooLook night;
  final TextDirection direction;

  static const double _sill = 22;

  @override
  void paint(Canvas canvas, Size size) {
    final garden = night.garden;
    final window = Rect.fromLTWH(0, 0, size.width, size.height - _sill);
    final arch = const NicheOutline(foot: 10).pathOf(window, direction);

    canvas
      ..save()
      ..clipPath(arch)
      ..drawRect(window, Paint()..color = garden.lampInk);
    paintGardenGlow(canvas, window.bottomCenter.translate(0, -26),
        size.width * .95, .25 + .75 * light, garden.sandBright);
    canvas
      ..restore()
      ..drawPath(
          arch,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.4
            ..color = Color.lerp(garden.line, garden.sandBright, light)!)
      ..drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(-6, window.bottom, size.width + 12, 6),
              const Radius.circular(3)),
          Paint()..color = Color.lerp(garden.line, garden.sand, light)!);
  }

  @override
  bool shouldRepaint(_WindowPainter old) =>
      old.light != light || old.night != night || old.direction != direction;
}
