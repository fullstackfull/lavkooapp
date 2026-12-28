import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// The basket a photo can fly to: an icon in the bottom bar, or at the foot of a product's page. It
/// answers with a small spring and a ring of light when something lands in it.
class BasketMark extends StatefulWidget {
  const BasketMark({super.key, required this.child});

  final Widget child;

  static final List<_BasketMarkState> _marks = [];

  /// The basket on the page the shopper is looking at, or null where it has none.
  static _BasketMarkState? get _visible {
    for (final mark in _marks.reversed) {
      if ((ModalRoute.of(mark.context)?.isCurrent ?? true) &&
          mark._place != null) {
        return mark;
      }
    }
    return null;
  }

  @override
  State<BasketMark> createState() => _BasketMarkState();
}

class _BasketMarkState extends State<BasketMark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _landed = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 520), value: 1);

  static final Animatable<double> _size = TweenSequence([
    TweenSequenceItem(tween: Tween<double>(begin: 1, end: .8), weight: 16),
    TweenSequenceItem(tween: Tween<double>(begin: .8, end: 1.24), weight: 30),
    TweenSequenceItem(tween: Tween<double>(begin: 1.24, end: .95), weight: 28),
    TweenSequenceItem(tween: Tween<double>(begin: .95, end: 1), weight: 26),
  ]);

  Rect? get _place {
    final box = context.findRenderObject();
    return box is RenderBox && box.attached && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
  }

  void _answer() {
    if (mounted) _landed.forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    BasketMark._marks.add(this);
  }

  @override
  void dispose() {
    BasketMark._marks.remove(this);
    _landed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _LandingLight(
            _landed, LavkooLook.of(context).garden.lampCard.colors[1]),
        child:
            ScaleTransition(scale: _size.animate(_landed), child: widget.child),
      );
}

class _LandingLight extends CustomPainter {
  _LandingLight(this.landed, this.colour) : super(repaint: landed);

  final Animation<double> landed;
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    if (!landed.isAnimating) return;
    final way = Curves.easeOut.transform(landed.value);
    canvas.drawCircle(
      size.center(Offset.zero),
      size.shortestSide * (.5 + .7 * way),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * (1 - way)
        ..color = colour.withValues(alpha: 1 - way),
    );
  }

  @override
  bool shouldRepaint(_LandingLight old) => old.colour != colour;
}

/// Sends a small copy of [image] from [photo] to the basket.
///
/// Called once the server has the product in the cart, and never waited for: the count beside the
/// icon is already right while the photo is on its way.
void flyToBasket(GlobalKey photo, String image) {
  final from = photo.currentContext;
  if (from == null) return;
  final look = LavkooLook.of(from);
  final motion = LavkooMotion.of(from);
  if (!motion.moves(MotionFeature.addToCart)) return;

  final box = from.findRenderObject();
  final basket = BasketMark._visible;
  final target = basket?._place;
  final overlay = Overlay.maybeOf(from, rootOverlay: true);
  if (box is! RenderBox || !box.attached || target == null || overlay == null) {
    return;
  }

  final seen = _pictureIn(box);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => _Flight(
      look: look,
      seen: seen,
      image: image,
      from: box.localToGlobal(Offset.zero) & box.size,
      to: target,
      duration: motion.time(MotionFeature.addToCart, 1.4),
      onLanded: () {
        entry
          ..remove()
          ..dispose();
        basket!._answer();
      },
    ),
  );
  overlay.insert(entry);
}

/// The largest picture that is drawn within [place], as it was decoded for it: what flies is there at once.
ui.Image? _pictureIn(RenderObject place) {
  RenderImage? largest;
  void look(RenderObject part) {
    if (part is RenderImage &&
        part.image != null &&
        part.hasSize &&
        part.size.longestSide > (largest?.size.longestSide ?? 0)) {
      largest = part;
    }
    part.visitChildren(look);
  }

  look(place);
  return largest?.image?.clone();
}

class _Flight extends StatefulWidget {
  const _Flight({
    required this.look,
    required this.seen,
    required this.image,
    required this.from,
    required this.to,
    required this.duration,
    required this.onLanded,
  });

  final LavkooLook look;

  /// The picture as it was seen where it flies from; where none was, [image] is fetched.
  final ui.Image? seen;
  final String image;
  final Rect from;
  final Rect to;
  final Duration duration;
  final VoidCallback onLanded;

  @override
  State<_Flight> createState() => _FlightState();
}

class _FlightState extends State<_Flight> with SingleTickerProviderStateMixin {
  late final AnimationController _way =
      AnimationController(vsync: this, duration: widget.duration)
        ..forward().whenComplete(widget.onLanded);

  static const double _start = 96;

  /// How large the photo still is half way and as it lands.
  static const double _half = .7;
  static const double _end = .18;

  Color get _light => widget.look.garden.lampCard.colors[1];

  @override
  void dispose() {
    _way.dispose();
    widget.seen?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final from = widget.from.center;
    final to = widget.to.center;
    // The photo rises a little before it falls into the basket.
    final top = Offset(
        from.dx + (to.dx - from.dx) * .35, math.min(from.dy, to.dy) - 40);

    return IgnorePointer(
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _way,
          builder: (context, photo) {
            final t = Curves.easeInOutCubic.transform(_way.value);
            final place = from * ((1 - t) * (1 - t)) +
                top * (2 * (1 - t) * t) +
                to * (t * t);
            final share = t < .5
                ? 1 - (1 - _half) * t * 2
                : _half - (_half - _end) * (t * 2 - 1);
            final size = math.min(_start, widget.from.shortestSide) * share;

            return Stack(children: [
              Positioned(
                left: place.dx - size / 2,
                top: place.dy - size / 2,
                width: size,
                height: size,
                child: Opacity(
                  opacity: t < .85 ? 1 : (1 - (t - .85) / .15 * .8),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.look.palette.surface,
                      boxShadow: [
                        BoxShadow(
                            color: _light.withValues(alpha: .5),
                            blurRadius: 18),
                      ],
                    ),
                    position: DecorationPosition.background,
                    child: DecoratedBox(
                      position: DecorationPosition.foreground,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: _light, width: 2),
                      ),
                      child: ClipOval(child: photo),
                    ),
                  ),
                ),
              ),
            ]);
          },
          child: widget.seen == null
              ? CustomImageWidget(
                  image: widget.image, drawnWidth: _start, fit: BoxFit.cover)
              : RawImage(image: widget.seen, fit: BoxFit.cover),
        ),
      ),
    );
  }
}
