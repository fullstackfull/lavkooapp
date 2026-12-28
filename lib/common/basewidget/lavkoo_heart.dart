import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_round_glass.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// The wishlist heart of a look. It fills when the server has the product on the list: with perfume,
/// from its foot, for a product the shopper has just put there.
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

  /// How long the liquid takes to rise, and how the heart gives way under it at the end.
  static const double _risen = .72;

  @override
  void didUpdateWidget(LavkooHeart old) {
    super.didUpdateWidget(old);
    final motion = LavkooMotion.of(context);
    if (widget.isAdded &&
        !old.isAdded &&
        widget.isNew &&
        motion.moves(MotionFeature.wishlist)) {
      _beat
        ..duration = motion.time(MotionFeature.wishlist, 2)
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
    final look = widget.look;
    final size = look.shape.iconSize;
    final perfume = look.garden.sand;
    final heart = AnimatedBuilder(
      animation: _beat,
      builder: (context, _) => CustomPaint(
        painter: _Ring(_beat.value, perfume),
        child: SizedBox.square(
          dimension: 40,
          child: Transform.scale(
            scale: _size.evaluate(_beat),
            child: _beat.isAnimating && _beat.value < _risen
                ? _rising(size, perfume, look.palette.text)
                : Icon(
                    widget.isAdded
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    size: size,
                    color: widget.isAdded ? perfume : look.palette.text,
                  ),
          ),
        ),
      ),
    );

    return Semantics(
      button: true,
      selected: widget.isAdded,
      label: getTranslated('wishlist', context),
      child: SizedBox.square(
        dimension: 48,
        child: Center(
          child:
              widget.isPlain ? heart : LavkooRoundPlate(size: 40, child: heart),
        ),
      ),
    );
  }

  Widget _rising(double size, Color perfume, Color ink) =>
      Stack(alignment: Alignment.center, children: [
        Icon(Icons.favorite_border_rounded, size: size, color: ink),
        ClipPath(
          clipper: _Liquid(_beat.value / _risen),
          child: Icon(Icons.favorite_rounded, size: size, color: perfume),
        ),
      ]);

  static final Animatable<double> _size = TweenSequence<double>([
    TweenSequenceItem(tween: ConstantTween<double>(1), weight: 60),
    TweenSequenceItem(tween: Tween<double>(begin: 1, end: 1.2), weight: 16),
    TweenSequenceItem(tween: Tween<double>(begin: 1.2, end: 1), weight: 24),
  ]);
}

/// As much of a heart as has filled up, under a surface that swings and comes to rest.
class _Liquid extends CustomClipper<Path> {
  const _Liquid(this.level);

  final double level;

  @override
  Path getClip(Size size) {
    final surface =
        size.height * (.86 - .74 * Curves.easeInOut.transform(level));
    final swing = size.height * .09 * (1 - level);
    final path = Path()..moveTo(0, size.height);
    for (double x = 0; x <= size.width; x++) {
      path.lineTo(x,
          surface + math.sin(x / size.width * 2 * math.pi + level * 9) * swing);
    }
    return path
      ..lineTo(size.width, size.height)
      ..close();
  }

  @override
  bool shouldReclip(_Liquid old) => old.level != level;
}

/// The one ring of light that leaves a heart once it is full.
class _Ring extends CustomPainter {
  const _Ring(this.t, this.color);

  final double t;
  final Color color;

  static const double _from = .64;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= _from || t >= 1) return;
    final way = (t - _from) / (1 - _from);
    canvas.drawCircle(
      size.center(Offset.zero),
      size.width * (.3 + .3 * way),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4 * (1 - way)
        ..color = color.withValues(alpha: 1 - way),
    );
  }

  @override
  bool shouldRepaint(_Ring old) => old.t != t || old.color != color;
}
