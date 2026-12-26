import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// Light and dark spread from the button that was tapped.
///
/// The colours being left are kept as one picture over the app, the app beneath takes the new ones
/// at once, and a hole opens in the picture. The pages are never moved or built again, so a scroll,
/// a form half filled in and the cart stay as they are.
class ThemeReveal extends StatefulWidget {
  const ThemeReveal({super.key, required this.child});

  final Widget child;

  /// Runs [apply], which changes the theme, and lets the change spread from the middle of [origin].
  static void change(BuildContext origin, VoidCallback apply) {
    final host = origin.findAncestorStateOfType<_ThemeRevealState>();
    final button = origin.findRenderObject();
    if (host == null || button is! RenderBox || !button.hasSize) {
      return apply();
    }
    host._spread(
      from: button.localToGlobal(button.size.center(Offset.zero)),
      time: LavkooMotion.of(origin).time(MotionFeature.themeReveal, 1.4),
      apply: apply,
    );
  }

  @override
  State<ThemeReveal> createState() => _ThemeRevealState();
}

class _ThemeRevealState extends State<ThemeReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock = AnimationController(vsync: this);
  final GlobalKey _page = GlobalKey();
  ui.Image? _left;
  Offset _from = Offset.zero;

  void _spread(
      {required Offset from,
      required Duration time,
      required VoidCallback apply}) {
    _finish();
    final page = _page.currentContext?.findRenderObject();
    if (time == Duration.zero || page is! RenderRepaintBoundary) return apply();

    final ui.Image picture;
    try {
      picture =
          page.toImageSync(pixelRatio: MediaQuery.devicePixelRatioOf(context));
    } on Object {
      // No memory for the picture, or nothing drawn yet: the colours simply change.
      return apply();
    }

    setState(() {
      _left = picture;
      _from = page.globalToLocal(from);
    });
    apply();
    // The frame that lays out the new colours is the heavy one; the hole opens after it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _left != picture) return;
      _clock
        ..duration = time
        ..forward(from: 0).whenComplete(() {
          if (mounted && _left == picture) _finish();
        });
    });
  }

  void _finish() {
    final picture = _left;
    if (picture == null) return;
    _clock
      ..stop()
      ..value = 0;
    setState(() => _left = null);
    WidgetsBinding.instance.addPostFrameCallback((_) => picture.dispose());
  }

  @override
  void dispose() {
    _clock.dispose();
    _left?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.expand,
        textDirection: TextDirection.ltr,
        children: [
          RepaintBoundary(key: _page, child: widget.child),
          if (_left case final picture?)
            IgnorePointer(
              child: CustomPaint(
                painter: _LeftColours(picture, _from, _clock),
              ),
            ),
        ],
      );
}

class _LeftColours extends CustomPainter {
  _LeftColours(this.picture, this.from, this.clock) : super(repaint: clock);

  final ui.Image picture;
  final Offset from;
  final Animation<double> clock;

  @override
  void paint(Canvas canvas, Size size) {
    final reach = Offset(
      math.max(from.dx, size.width - from.dx),
      math.max(from.dy, size.height - from.dy),
    ).distance;
    final screen = Offset.zero & size;
    final opened = const Cubic(.32, .72, 0, 1).transform(clock.value);

    canvas
      ..clipPath(Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(screen)
        ..addOval(Rect.fromCircle(center: from, radius: reach * opened)))
      ..drawImageRect(
        picture,
        Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()),
        screen,
        Paint(),
      );
  }

  @override
  bool shouldRepaint(_LeftColours old) =>
      old.picture != picture || old.from != from;
}
