import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';

/// The basket a photo can fly to: an icon in the bottom bar, or at the foot of a product's page.
class BasketMark extends StatefulWidget {
  const BasketMark({super.key, required this.child});

  final Widget child;

  static final List<_BasketMarkState> _marks = [];

  /// The basket on the page the shopper is looking at, or null where it has none.
  static Rect? get _visible {
    for (final mark in _marks.reversed) {
      final box = mark.context.findRenderObject();
      if ((ModalRoute.of(mark.context)?.isCurrent ?? true) &&
          box is RenderBox &&
          box.attached &&
          box.hasSize) {
        return box.localToGlobal(Offset.zero) & box.size;
      }
    }
    return null;
  }

  @override
  State<BasketMark> createState() => _BasketMarkState();
}

class _BasketMarkState extends State<BasketMark> {
  @override
  void initState() {
    super.initState();
    BasketMark._marks.add(this);
  }

  @override
  void dispose() {
    BasketMark._marks.remove(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Sends a small copy of [image] from [photo] to the basket.
///
/// Called once the server has the product in the cart, and never waited for: the count beside the
/// icon is already right while the photo is on its way.
void flyToBasket(GlobalKey photo, String image) {
  final from = photo.currentContext;
  if (from == null) return;
  final look = LavkooLook.maybeOf(from);
  final motion = LavkooMotion.of(from);
  if (look == null || !motion.moves(MotionFeature.addToCart)) return;

  final box = from.findRenderObject();
  final basket = BasketMark._visible;
  final overlay = Overlay.maybeOf(from, rootOverlay: true);
  if (box is! RenderBox || !box.attached || basket == null || overlay == null) {
    return;
  }

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => _Flight(
      look: look,
      image: image,
      from: box.localToGlobal(Offset.zero) & box.size,
      to: basket,
      duration: motion.time(MotionFeature.addToCart, 1.9),
      onLanded: () => entry
        ..remove()
        ..dispose(),
    ),
  );
  overlay.insert(entry);
}

class _Flight extends StatefulWidget {
  const _Flight({
    required this.look,
    required this.image,
    required this.from,
    required this.to,
    required this.duration,
    required this.onLanded,
  });

  final LavkooLook look;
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

  static const double _start = 132;
  static const double _end = 24;

  @override
  void dispose() {
    _way.dispose();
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
            final size =
                math.min(_start, widget.from.shortestSide) * (1 - t) + _end * t;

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
                      color: widget.look.palette.surface,
                      borderRadius: BorderRadius.circular(size * .24),
                      boxShadow: widget.look.softShadow(.7),
                    ),
                    child: ClipRRect(
                        borderRadius: BorderRadius.circular(size * .24),
                        child: photo),
                  ),
                ),
              ),
            ]);
          },
          child: CustomImageWidget(image: widget.image, fit: BoxFit.contain),
        ),
      ),
    );
  }
}
