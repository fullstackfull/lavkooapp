import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/shown_product.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/theme/experience/experience.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';

/// What the shop clears, on a brass rail: every thing is a swing tag that hangs from it by its cord, with how much is taken off it on the
/// head of the tag.
class ClearanceRail extends StatelessWidget {
  const ClearanceRail(
      {super.key,
      required this.products,
      required this.place,
      required this.columns,
      this.hasButton = true});

  final List<Product> products;
  final String place;

  /// Null is one long rail that slides.
  final int? columns;
  final bool hasButton;

  @override
  Widget build(BuildContext context) => ShownProducts(
        count: products.length,
        columns: columns,
        width: 172,
        gap: 14,
        along: const BrassRail(),
        item: (context, at, width) => _SwingsWithTheRail(
          key: ValueKey(products[at].id),
          child: _SwingTag(
            products[at],
            place: place,
            photoHeight:
                ShownProduct.heightFor(context, width - _SwingTag.air * 2),
            hasButton: hasButton,
          ),
        ),
      );
}

/// A rail of brass from one edge to the other, that things hang from.
class BrassRail extends StatelessWidget {
  const BrassRail({super.key});

  static const double thick = 6;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return SizedBox(
      height: thick,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [look.night.garden.sandBright, look.garden.sand],
          ),
          boxShadow: [
            BoxShadow(
                color: look.garden.shade,
                offset: const Offset(0, 4),
                blurRadius: 6),
          ],
        ),
      ),
    );
  }
}

/// Stays a little behind when the rail is pushed, and swings out when it stops.
class _SwingsWithTheRail extends StatefulWidget {
  const _SwingsWithTheRail({super.key, required this.child});

  final Widget child;

  @override
  State<_SwingsWithTheRail> createState() => _SwingsWithTheRailState();
}

class _SwingsWithTheRailState extends State<_SwingsWithTheRail>
    with SingleTickerProviderStateMixin {
  static const SpringDescription _cord =
      SpringDescription(mass: 1, stiffness: 90, damping: 7);

  /// The angle for each pixel the rail is pushed in a frame, and the farthest off the plumb line.
  static const double _behind = .0014;
  static const double _farthest = .06;

  late final AnimationController _angle =
      AnimationController.unbounded(vsync: this);
  ScrollPosition? _rail;
  double _at = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _rail?.removeListener(_pushed);
    _rail = LavkooMotion.of(context).moves(MotionFeature.page)
        ? Scrollable.maybeOf(context, axis: Axis.horizontal)?.position
        : null;
    if (_rail case final rail?) {
      _at = rail.hasPixels ? rail.pixels : 0;
      rail.addListener(_pushed);
    } else {
      _angle.value = 0;
    }
  }

  @override
  void dispose() {
    _rail?.removeListener(_pushed);
    _angle.dispose();
    super.dispose();
  }

  void _pushed() {
    final rail = _rail!;
    final pushed = rail.pixels - _at;
    _at = rail.pixels;
    final behind = rail.axisDirection == AxisDirection.left ? pushed : -pushed;
    _angle.animateWith(SpringSimulation(
        _cord,
        (_angle.value + behind * _behind).clamp(-_farthest, _farthest),
        0,
        _angle.velocity));
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _angle,
        builder: (context, child) => Transform.rotate(
            angle: _angle.value, alignment: Alignment.topCenter, child: child),
        child: widget.child,
      );
}

class _SwingTag extends StatelessWidget {
  const _SwingTag(this.product,
      {required this.place,
      required this.photoHeight,
      required this.hasButton});

  final Product product;
  final String place;
  final double photoHeight;
  final bool hasButton;

  /// Between the edge of the tag and what it carries.
  static const double air = 9;

  /// From the rail to the upper edge of the tag.
  static const double _cord = 30;

  /// The head of the tag, with the hole for the cord and the saving.
  static const double _head = 58;
  static const double _hole = 14;
  static const TagOutline _outline = TagOutline(
      tiedAt: AlignmentDirectional.topCenter,
      cut: 34,
      corner: 20,
      hole: 5,
      holeAt: _hole);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final saving = ProductWidget.savingOf(product);

    return CustomPaint(
      foregroundPainter: _LoopPainter(look.garden.sand),
      child: Padding(
        padding: const EdgeInsets.only(top: _cord),
        child: LavkooPane(
          outline: _outline,
          padding: const EdgeInsets.fromLTRB(air, 0, air, 12),
          child: ShownProduct(
            product,
            place: place,
            photoHeight: photoHeight,
            outline: RoundOutline.all(14),
            hasButton: hasButton,
            air: const EdgeInsets.symmetric(horizontal: 5),
            stand: (context, photo) => Column(children: [
              SizedBox(
                height: _head,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, _hole + 8, 24, 2),
                  child: saving == null
                      ? null
                      : FittedBox(
                          child: Text(
                            saving,
                            textDirection: TextDirection.ltr,
                            textScaler: TextScaler.noScaling,
                            style: look.figure(30, color: look.garden.sandText),
                          ),
                        ),
                ),
              ),
              photo,
            ]),
          ),
        ),
      ),
    );
  }
}

/// The cord of a swing tag: over the rail, and down through the hole.
class _LoopPainter extends CustomPainter {
  const _LoopPainter(this.color);

  final Color color;

  static const double _wide = 7;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    const foot = _SwingTag._cord + _SwingTag._hole;
    canvas.drawPath(
      Path()
        ..moveTo(x, foot)
        ..quadraticBezierTo(x - _wide, foot * .5, x - _wide, BrassRail.thick)
        ..arcToPoint(Offset(x + _wide, BrassRail.thick),
            radius: const Radius.circular(_wide))
        ..quadraticBezierTo(x + _wide, foot * .5, x, foot),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_LoopPainter old) => old.color != color;
}
