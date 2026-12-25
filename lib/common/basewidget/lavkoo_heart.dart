import 'package:flutter/material.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// The wishlist heart of a look. It fills when the server has the product on the list, and beats
/// once for a product the shopper has just put there.
class LavkooHeart extends StatefulWidget {
  const LavkooHeart({
    super.key,
    required this.look,
    required this.isAdded,
    this.isNew = false,
    this.isPlain = false,
  });

  final LavkooLook look;
  final bool isAdded;
  final bool isNew;

  /// Without a plate of its own, where it already lies on one.
  final bool isPlain;

  @override
  State<LavkooHeart> createState() => _LavkooHeartState();
}

class _LavkooHeartState extends State<LavkooHeart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _beat = AnimationController(vsync: this);

  @override
  void didUpdateWidget(LavkooHeart old) {
    super.didUpdateWidget(old);
    final motion = LavkooMotion.of(context);
    if (widget.isAdded &&
        !old.isAdded &&
        widget.isNew &&
        motion.moves(MotionFeature.wishlist)) {
      _beat
        ..duration = motion.time(MotionFeature.wishlist, 1.2)
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _beat.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = widget.look.palette;
    final size = widget.look.shape.iconSize;

    return Semantics(
      button: true,
      selected: widget.isAdded,
      label: getTranslated('wishlist', context),
      child: SizedBox.square(
        dimension: 48,
        child: Center(
          child: DecoratedBox(
            decoration: widget.isPlain
                ? const BoxDecoration()
                : BoxDecoration(
                    color: palette.surface.withValues(alpha: .92),
                    shape: BoxShape.circle,
                    border: widget.look.hairline,
                  ),
            child: SizedBox.square(
              dimension: 36,
              child: AnimatedBuilder(
                animation: _beat,
                builder: (context, heart) => CustomPaint(
                  painter: _Ring(_beat.value, palette.accent),
                  child: Transform.scale(
                      scale: _size.evaluate(_beat), child: heart),
                ),
                child: Icon(
                  widget.isAdded
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: size,
                  color: widget.isAdded ? palette.error : palette.text,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static final Animatable<double> _size = TweenSequence<double>([
    TweenSequenceItem(tween: Tween<double>(begin: 1, end: .82), weight: 30),
    TweenSequenceItem(tween: Tween<double>(begin: .82, end: 1.18), weight: 35),
    TweenSequenceItem(tween: Tween<double>(begin: 1.18, end: 1), weight: 35),
  ]);
}

/// The one ring that leaves a heart as it fills.
class _Ring extends CustomPainter {
  const _Ring(this.t, this.color);

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= .3 || t >= 1) return;
    final way = (t - .3) / .7;
    canvas.drawCircle(
      size.center(Offset.zero),
      size.width * (.3 + .32 * way),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4 * (1 - way)
        ..color = color.withValues(alpha: 1 - way),
    );
  }

  @override
  bool shouldRepaint(_Ring old) => old.t != t || old.color != color;
}
