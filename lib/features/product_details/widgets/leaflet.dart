import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';

/// The sheet that lies folded in the box of a product. It opens once as its page does, and the folds stay in the paper.
class Leaflet extends StatelessWidget {
  const Leaflet({super.key, required this.child});

  final Widget child;

  /// How much of it is seen before it opens.
  static const double _folded = .3;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final motion = LavkooMotion.of(context);
    final moves = motion.moves(MotionFeature.page);
    final words = Padding(
        padding: const EdgeInsets.fromLTRB(24, 26, 24, 34), child: child);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: moves ? _folded : 1, end: 1),
      duration: moves ? motion.time(MotionFeature.page, 1.6) : Duration.zero,
      curve: Curves.easeOutCubic,
      builder: (context, open, words) => ClipRect(
        clipper: const _AirBeside(),
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: open,
          child: CustomPaint(
              painter: _FoldedPaper(look, isBent: 1 - open), child: words),
        ),
      ),
      child: words,
    );
  }
}

/// Cuts what is not open yet off at its foot, and leaves the shade beside the sheet.
class _AirBeside extends CustomClipper<Rect> {
  const _AirBeside();

  static const double _air = 40;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-_air, -_air, size.width + _air, size.height + _air);

  @override
  bool shouldReclip(_AirBeside old) => false;
}

class _FoldedPaper extends CustomPainter {
  const _FoldedPaper(this.look, {required this.isBent});

  final LavkooLook look;

  /// How far the folds still stand up, from 1 as it lay in its box to 0.
  final double isBent;

  static const double _panel = 176;
  static const double _in = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final folds = (size.height / _panel).round().clamp(1, 400);
    final panel = size.height / folds;
    final sheet = _edge(size, folds, panel);

    for (final shade in PaneDecoration.paneShade(look)) {
      canvas.drawRect(
          (shade.offset & size).inflate(shade.spreadRadius), shade.toPaint());
    }
    canvas
      ..drawPath(sheet, Paint()..color = look.palette.surface)
      ..save()
      ..clipPath(sheet);
    final seen = canvas.getLocalClipBounds();
    for (var at = (seen.top / panel).floor().clamp(0, folds);
        at < folds && at * panel < seen.bottom;
        at++) {
      _bend(canvas, Rect.fromLTWH(0, at * panel, size.width, panel),
          isLeaningBack: at.isOdd, isLast: at == folds - 1);
    }
    canvas
      ..restore()
      ..drawPath(
          sheet,
          Paint()
            ..style = PaintingStyle.stroke
            ..color = look.garden.line);
  }

  /// Its sides go in a little at every other fold, as they do on paper that was folded.
  Path _edge(Size size, int folds, double panel) {
    double inAt(int fold) => fold.isOdd ? _in : 0;
    final path = Path()..moveTo(0, 0);
    for (var fold = 0; fold <= folds; fold++) {
      path.lineTo(size.width - inAt(fold), fold * panel);
    }
    for (var fold = folds; fold > 0; fold--) {
      path.lineTo(inAt(fold), fold * panel);
    }
    return path..close();
  }

  void _bend(Canvas canvas, Rect panel,
      {required bool isLeaningBack, required bool isLast}) {
    final dark = (look.isDark ? .3 : .055) + .12 * isBent;
    final shade = look.garden.shade;
    canvas.drawRect(
        panel,
        Paint()
          ..shader = LinearGradient(
            begin: isLeaningBack ? Alignment.topCenter : Alignment.bottomCenter,
            end: isLeaningBack ? Alignment.bottomCenter : Alignment.topCenter,
            colors: [shade.withValues(alpha: dark), shade.withValues(alpha: 0)],
            stops: const [0, .55],
          ).createShader(panel));
    if (isLast) return;
    final ink = isLeaningBack
        ? look.garden.edgeLit.withValues(alpha: look.isDark ? .22 : .9)
        : look.garden.strongLine;
    // It is seen at the sides, where nothing is written.
    canvas.drawRect(
        Rect.fromLTWH(0, panel.bottom - .5, panel.width, 1),
        Paint()
          ..shader = LinearGradient(
            colors: [
              ink,
              ink.withValues(alpha: 0),
              ink.withValues(alpha: 0),
              ink
            ],
            stops: const [.02, .16, .84, .98],
          ).createShader(panel));
  }

  @override
  bool shouldRepaint(_FoldedPaper old) =>
      old.isBent != isBent || old.look != look;
}
