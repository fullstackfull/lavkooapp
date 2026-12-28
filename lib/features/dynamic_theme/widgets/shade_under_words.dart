import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_emerging.dart';

/// Words that stand on a picture itself, with the night of the brand under them: as far as they
/// reach, however many or large they are, and a little further, where it runs out.
class ShadeUnderWords extends StatelessWidget {
  const ShadeUnderWords({
    super.key,
    required this.child,
    this.isAtTheTop = false,
    this.reach = 1,
  });

  final Widget child;

  /// Whether the words hang from the top of the picture and not stand at its foot.
  final bool isAtTheTop;

  /// How much of the way it fades over is left, of 1.
  final double reach;

  /// How dark it is where the words begin: enough for pale letters over a white picture.
  static const double _least = .66;
  static const double _most = .9;
  static const double _runsOut = 96;

  @override
  Widget build(BuildContext context) {
    final fades = _runsOut * reach;
    return CustomPaint(
      painter: _Shade(isAtTheTop: isAtTheTop, fades: fades),
      child: Padding(
        padding: EdgeInsets.only(
            top: isAtTheTop ? 0 : fades, bottom: isAtTheTop ? fades : 0),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}

class _Shade extends CustomPainter {
  const _Shade({required this.isAtTheTop, required this.fades});

  final bool isAtTheTop;
  final double fades;

  @override
  void paint(Canvas canvas, Size size) {
    final whole = Offset.zero & size;
    canvas.drawRect(
      whole,
      Paint()
        ..shader = LinearGradient(
          begin: isAtTheTop ? Alignment.topCenter : Alignment.bottomCenter,
          end: isAtTheTop ? Alignment.bottomCenter : Alignment.topCenter,
          stops: [0, 1 - fades / size.height, 1],
          colors: [
            for (final depth in const [
              ShadeUnderWords._most,
              ShadeUnderWords._least,
              0.0
            ])
              LavkooEmergingPicture.night.withValues(alpha: depth),
          ],
        ).createShader(whole),
    );
  }

  @override
  bool shouldRepaint(_Shade old) =>
      old.isAtTheTop != isAtTheTop || old.fades != fades;
}
