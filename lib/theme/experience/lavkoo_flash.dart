import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';

/// Lights a pane up when what it shows has changed, and lets the light go out again: the eye is
/// told where something is new, and nothing changes its place.
///
/// What is seen for the first time is not new, and nothing lights up where nothing may move.
class LavkooFlash extends StatefulWidget {
  const LavkooFlash({
    super.key,
    required this.of,
    required this.outline,
    required this.child,
  });

  /// What the pane shows, such as the words of its figure.
  final Object? of;
  final PaneOutline outline;
  final Widget child;

  static const Duration time = Duration(milliseconds: 900);

  @override
  State<LavkooFlash> createState() => _LavkooFlashState();
}

class _LavkooFlashState extends State<LavkooFlash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _going =
      AnimationController(vsync: this, duration: LavkooFlash.time, value: 1);

  @override
  void didUpdateWidget(LavkooFlash old) {
    super.didUpdateWidget(old);
    if (old.of != widget.of && LavkooMotion.of(context).distance > 0) {
      _going.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _going.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        foregroundPainter: _Light(
          going: _going,
          outline: widget.outline,
          color: LavkooLook.of(context).garden.sandBright,
          direction: Directionality.of(context),
        ),
        child: widget.child,
      );
}

class _Light extends CustomPainter {
  _Light({
    required this.going,
    required this.outline,
    required this.color,
    required this.direction,
  }) : super(repaint: going);

  final Animation<double> going;
  final PaneOutline outline;
  final Color color;
  final TextDirection direction;

  static const double _brightest = .2;

  @override
  void paint(Canvas canvas, Size size) {
    final left = 1 - Curves.easeOutCubic.transform(going.value);
    if (left == 0) return;
    final path = outline.pathOf(Offset.zero & size, direction);
    canvas
      ..drawPath(
          path, Paint()..color = color.withValues(alpha: _brightest * left))
      ..drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = color.withValues(alpha: left));
  }

  @override
  bool shouldRepaint(_Light old) =>
      old.going != going ||
      old.outline != outline ||
      old.color != color ||
      old.direction != direction;
}
