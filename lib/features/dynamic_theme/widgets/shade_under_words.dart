import 'package:flutter/material.dart';

/// Words that stand on a picture itself, with the night of the brand under them: as far as they
/// reach, however many or large they are, and a little further, where it runs out.
class ShadeUnderWords extends StatelessWidget {
  const ShadeUnderWords({
    super.key,
    required this.child,
    this.isAtTheTop = false,
    this.takesRoom = true,
    this.reach = 1,
    this.color = night,
  });

  final Widget child;

  /// Whether the words hang from the top of the picture and not stand at its foot.
  final bool isAtTheTop;

  /// Whether what it fades over is room of its own, and not a part of the picture beside it.
  final bool takesRoom;

  /// How much of the way it fades over is left, of 1.
  final double reach;

  /// What the picture is shaded with: the shop's night, or a pale mist under dark letters.
  final Color color;

  /// What is written here is read against this by day as by night.
  static const Color night = Color(0xFF04231A);

  /// How dark it is where the words begin: enough for pale letters over a white picture.
  static const double _least = .66;
  static const double _most = .9;
  static const double _runsOut = 96;

  @override
  Widget build(BuildContext context) {
    final fades = _runsOut * reach;
    return CustomPaint(
      painter: _Shade(
          isAtTheTop: isAtTheTop,
          fades: fades,
          takesRoom: takesRoom,
          color: color),
      child: Padding(
        padding: EdgeInsets.only(
            top: isAtTheTop || !takesRoom ? 0 : fades,
            bottom: isAtTheTop && takesRoom ? fades : 0),
        child: SizedBox(width: double.infinity, child: child),
      ),
    );
  }
}

class _Shade extends CustomPainter {
  const _Shade({
    required this.isAtTheTop,
    required this.fades,
    required this.takesRoom,
    required this.color,
  });

  final bool isAtTheTop;
  final double fades;
  final bool takesRoom;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final beyond = takesRoom ? 0.0 : fades;
    final whole = Rect.fromLTRB(0, isAtTheTop ? 0 : -beyond, size.width,
        size.height + (isAtTheTop ? beyond : 0));
    canvas.drawRect(
      whole,
      Paint()
        ..shader = LinearGradient(
          begin: isAtTheTop ? Alignment.topCenter : Alignment.bottomCenter,
          end: isAtTheTop ? Alignment.bottomCenter : Alignment.topCenter,
          stops: [0, 1 - fades / whole.height, 1],
          colors: [
            for (final depth in const [
              ShadeUnderWords._most,
              ShadeUnderWords._least,
              0.0
            ])
              color.withValues(alpha: depth),
          ],
        ).createShader(whole),
    );
  }

  @override
  bool shouldRepaint(_Shade old) =>
      old.isAtTheTop != isAtTheTop ||
      old.fades != fades ||
      old.takesRoom != takesRoom ||
      old.color != color;
}
