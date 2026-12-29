import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// Two linked rings with a light that runs along them: LAVKOO is at work on it.
///
/// It stands only where something is really being waited for. Where nothing may move the rings are
/// lit as a whole.
class LavkooRings extends StatefulWidget {
  const LavkooRings({super.key, this.width = 64, this.color, this.label});

  final double width;

  /// The light's colour; the rest of the rings is a shade of it.
  final Color? color;

  /// What a screen reader says is being waited for.
  final String? label;

  static const Duration _round = Duration(milliseconds: 1500);

  @override
  State<LavkooRings> createState() => _LavkooRingsState();
}

class _LavkooRingsState extends State<LavkooRings>
    with SingleTickerProviderStateMixin {
  late final AnimationController _run =
      AnimationController(vsync: this, duration: LavkooRings._round);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final mayRun = LavkooMotion.of(context).distance > 0;
    if (mayRun && !_run.isAnimating) _run.repeat();
    if (!mayRun) _run.stop();
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: widget.label,
        liveRegion: widget.label != null,
        child: RepaintBoundary(
          child: CustomPaint(
            size: Size(widget.width, widget.width / 2),
            painter: _RingsPainter(
              _run,
              color: widget.color ?? LavkooLook.of(context).garden.sand,
              isLit: LavkooMotion.of(context).distance == 0,
            ),
          ),
        ),
      );
}

class _RingsPainter extends CustomPainter {
  _RingsPainter(this.run, {required this.color, required this.isLit})
      : super(repaint: run);

  final Animation<double> run;
  final Color color;
  final bool isLit;

  /// How much of the rings the light covers.
  static const double _light = .24;
  static const Size _drawn = Size(96, 48);

  static final Path _rings = Path()
    ..moveTo(48, 24)
    ..cubicTo(42, 13, 34, 6, 24, 6)
    ..arcToPoint(const Offset(24, 42),
        radius: const Radius.circular(18), largeArc: true, clockwise: false)
    ..cubicTo(34, 42, 42, 35, 48, 24)
    ..cubicTo(54, 13, 62, 6, 72, 6)
    ..arcToPoint(const Offset(72, 42),
        radius: const Radius.circular(18), largeArc: true)
    ..cubicTo(62, 42, 54, 35, 48, 24)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / _drawn.width);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 4;
    canvas.drawPath(
        _rings, line..color = color.withValues(alpha: isLit ? .9 : .26));
    if (isLit) return;

    final whole = _rings.computeMetrics().first;
    final from = run.value * whole.length;
    final to = from + _light * whole.length;
    line.color = color;
    canvas.drawPath(whole.extractPath(from, to), line);
    if (to > whole.length) {
      canvas.drawPath(whole.extractPath(0, to - whole.length), line);
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) =>
      old.color != color || old.isLit != isLit;
}
