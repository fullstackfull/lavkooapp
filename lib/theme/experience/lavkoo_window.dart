import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';

/// A photograph set into the garden: cut to its outline, a little dimmed after dark, and lit on its
/// upper edge like everything else there.
class LavkooWindow extends StatelessWidget {
  const LavkooWindow({
    super.key,
    required this.outline,
    required this.child,
    this.isDimmed = true,
  });

  final PaneOutline outline;
  final Widget child;

  /// Whether the night takes a little of its brightness, so that a white photograph is not the
  /// brightest lamp of a dark page.
  final bool isDimmed;

  static const Color nightShade = Color(0x2403110B);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final direction = Directionality.of(context);

    return CustomPaint(
      foregroundPainter: _EdgePainter(
        outline,
        direction: direction,
        edge: look.isDark ? look.garden.edgeLit : const Color(0xE6FFFFFF),
        line: look.isDark ? look.garden.line : const Color(0x24063522),
      ),
      child: _cut(
        direction,
        look.isDark && isDimmed
            ? DecoratedBox(
                position: DecorationPosition.foreground,
                decoration: const BoxDecoration(color: nightShade),
                child: child,
              )
            : child,
      ),
    );
  }

  Widget _cut(TextDirection direction, Widget child) => outline.isRound
      ? ClipRRect(clipper: _RoundClipper(outline, direction), child: child)
      : ClipPath(clipper: OutlineClipper(outline, direction), child: child);
}

/// A photograph at the head of a pane whose foot goes over into the pane, so that no line is drawn
/// between the two.
class LavkooGoingOver extends StatelessWidget {
  const LavkooGoingOver({super.key, required this.into, required this.child});

  /// The colour of the pane right under the photograph.
  final Color into;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.passthrough,
        clipBehavior: Clip.none,
        children: [
          child,
          if (LavkooLook.of(context).isDark)
            const Positioned.fill(
                child: IgnorePointer(
                    child: ColoredBox(color: LavkooWindow.nightShade))),
          // One pixel further than the photograph, or a line of it would be seen beside the pane.
          Positioned.fill(
            left: -1,
            right: -1,
            bottom: -1,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      into.withValues(alpha: 0),
                      into.withValues(alpha: 0),
                      into.withValues(alpha: .5),
                      into,
                    ],
                    stops: const [0, .7, .9, 1],
                  ),
                ),
              ),
            ),
          ),
        ],
      );
}

/// Cuts what it holds to an outline of the garden.
class OutlineClipper extends CustomClipper<Path> {
  const OutlineClipper(this.outline, this.direction);

  final PaneOutline outline;
  final TextDirection direction;

  @override
  Path getClip(Size size) => outline.pathOf(Offset.zero & size, direction);

  @override
  bool shouldReclip(OutlineClipper old) =>
      old.outline != outline || old.direction != direction;
}

class _RoundClipper extends CustomClipper<RRect> {
  const _RoundClipper(this.outline, this.direction);

  final PaneOutline outline;
  final TextDirection direction;

  @override
  RRect getClip(Size size) => outline.roundOf(Offset.zero & size, direction)!;

  @override
  bool shouldReclip(_RoundClipper old) =>
      old.outline != outline || old.direction != direction;
}

class _EdgePainter extends CustomPainter {
  const _EdgePainter(this.outline,
      {required this.direction, required this.edge, required this.line});

  final PaneOutline outline;
  final TextDirection direction;
  final Color edge;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).deflate(.5);
    canvas.drawPath(
      outline.pathOf(box, direction),
      Paint()
        ..style = PaintingStyle.stroke
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [edge, line, line],
          stops: const [0, .42, 1],
        ).createShader(box),
    );
  }

  @override
  bool shouldRepaint(_EdgePainter old) =>
      old.outline != outline ||
      old.direction != direction ||
      old.edge != edge ||
      old.line != line;
}

/// The niche: the window of whatever is counted or sold, a category, a small product picture, a
/// thumbnail. The chosen one has a ring of lamplight round it.
class LavkooNiche extends StatelessWidget {
  const LavkooNiche({
    super.key,
    required this.child,
    this.width = 84,
    this.height = 104,
    this.isChosen = false,
  });

  final Widget child;
  final double width;
  final double height;
  final bool isChosen;

  static const double _ring = 2;
  static const double _air = 2.5;

  double get _foot => (width * .19).clamp(8, 20);

  @override
  Widget build(BuildContext context) {
    final garden = LavkooLook.of(context).garden;
    final around = isChosen ? _ring + _air : 0.0;

    return SizedBox(
      width: width,
      height: height,
      child: AnimatedContainer(
        duration: LavkooMotion.of(context).duration * .6,
        padding: EdgeInsets.all(around),
        decoration: ShapeDecoration(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(width / 2),
              bottom: Radius.circular(_foot + around),
            ),
            side: BorderSide(
              color: isChosen ? garden.sand : garden.sand.withValues(alpha: 0),
              width: _ring,
            ),
          ),
        ),
        child: LavkooWindow(
          outline: NicheOutline(foot: _foot),
          child: child,
        ),
      ),
    );
  }
}

/// A round photograph, and a ring of light a little way off it.
class LavkooMedal extends StatelessWidget {
  const LavkooMedal({
    super.key,
    required this.child,
    this.size = 76,
    this.isChosen = false,
  });

  final Widget child;
  final double size;
  final bool isChosen;

  static const double _away = 4.5;

  @override
  Widget build(BuildContext context) {
    final garden = LavkooLook.of(context).garden;

    return CustomPaint(
      painter: _RingPainter(
        from: garden.sand.withValues(alpha: isChosen ? 1 : .85),
        to: garden.sand.withValues(alpha: isChosen ? 1 : .16),
        width: isChosen ? 2 : 1.4,
      ),
      child: SizedBox.square(
        dimension: size,
        child: Padding(
          padding: const EdgeInsets.all(_away),
          child: LavkooWindow(
            outline: RoundOutline.all(size / 2),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(
      {required this.from, required this.to, required this.width});

  final Color from;
  final Color to;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final box = Offset.zero & size;
    canvas.drawOval(
      box.deflate(width / 2),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [from, to],
        ).createShader(box),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.from != from || old.to != to || old.width != width;
}
