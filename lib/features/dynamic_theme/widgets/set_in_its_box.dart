import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/orders_from_a_card.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/common/page/lavkoo_price_tag.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/section_stage.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/theme_section_shell.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/favourite_button_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A set that is bought together, in one open box: what is in it looks out over the edge, one more after the other, around the box goes a
/// ribbon with a tag on it for what the whole set takes off, and on its front stands what each thing is and costs. A thing that is in the
/// bag already has a ring of light around it.
class SetInItsBox extends StatefulWidget {
  const SetInItsBox({
    super.key,
    required this.products,
    required this.place,
    this.saving = 0,
  });

  final List<Product> products;

  /// Names the section, see [ProductPhoto.place].
  final String place;

  /// How many hundredths the bag takes off once all of them are in it, or nothing.
  final int saving;

  @override
  State<SetInItsBox> createState() => _SetInItsBoxState();
}

class _SetInItsBoxState extends State<SetInItsBox> {
  /// The photographs, each of which flies into the bag from where it looks out.
  final Map<int?, GlobalKey> _photos = {};

  /// The codes of the shades that were picked.
  final Map<int?, String?> _shades = {};

  GlobalKey _photoOf(Product product) =>
      _photos.putIfAbsent(product.id, GlobalKey.new);

  @override
  Widget build(BuildContext context) {
    final saving = widget.saving;
    final products = widget.products;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: SectionEdge.of(context)),
      child: Column(children: [
        _LookingOut([
          for (final product in products)
            ProductPhoto(product,
                key: ValueKey(product.id),
                photo: _photoOf(product),
                place: widget.place,
                hasSigns: false,
                heart: const SizedBox.shrink(),
                picture: ProductShades.photoOf(product, _shades[product.id])),
        ]),
        SectionPart(
          index: 1,
          child: Stack(clipBehavior: Clip.none, children: [
            LavkooPane(
              kind: PaneKind.solid,
              outline: const RoundOutline(BorderRadius.vertical(
                  top: Radius.circular(5), bottom: Radius.circular(24))),
              padding: EdgeInsets.fromLTRB(
                  16, _Ribbon.height + (saving > 0 ? 0 : 8), 16, 8),
              child: Column(children: [
                if (saving > 0) _Saving(saving),
                for (final (at, product) in products.indexed) ...[
                  if (at > 0)
                    Divider(
                        height: 1, color: LavkooLook.of(context).garden.line),
                  _InTheBox(
                    product,
                    key: ValueKey(product.id),
                    place: widget.place,
                    photo: _photoOf(product),
                    shade: _shades[product.id],
                    onPick: (shade) =>
                        setState(() => _shades[product.id] = shade),
                  ),
                ],
              ]),
            ),
            const Positioned(left: 0, right: 0, top: 0, child: _Ribbon()),
          ]),
        ),
      ]),
    );
  }
}

/// The things of the set beside each other, as far as they look out of the box.
class _LookingOut extends StatelessWidget {
  const _LookingOut(this.photos);

  final List<ProductPhoto> photos;

  static const double _between = 26;
  static const double _widest = 118;
  static const double _rise = 1.2;

  /// How many have room beside each other on a phone; more of them slide.
  static const int _beside = 3;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final room =
        MediaQuery.sizeOf(context).width - SectionEdge.of(context) * 2 - 24;
    final shown = math.min(photos.length, _beside);
    final width = math.min(_widest, (room - _between * (shown - 1)) / shown);
    final high = width * _rise;

    return SizedBox(
      height: high + 6,
      child: ClipRect(
        clipper: const _OverTheEdge(),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: photos.length > _beside
              ? null
              : const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: room),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              for (final (at, photo) in photos.indexed) ...[
                if (at > 0)
                  SizedBox(
                    width: _between,
                    child: Icon(Icons.add_rounded,
                        size: 20, color: look.garden.sandText),
                  ),
                SectionPart(
                  index: at,
                  child: Padding(
                    // They are not all as high as each other.
                    padding: EdgeInsets.only(top: at.isOdd ? 0 : 6),
                    child: SizedBox(
                        width: width, height: high, child: _Ringed(photo)),
                  ),
                ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}

/// All that is above the edge of the box, however far it throws its light to the sides.
class _OverTheEdge extends CustomClipper<Rect> {
  const _OverTheEdge();

  @override
  Rect getClip(Size size) => Rect.fromLTRB(0, -20, size.width, size.height);

  @override
  bool shouldReclip(_OverTheEdge old) => false;
}

/// A photograph, with a ring of light around it once its product is in the bag.
class _Ringed extends StatelessWidget {
  const _Ringed(this.photo);

  final ProductPhoto photo;

  static const double _ring = 2;
  static const double _air = 2;

  @override
  Widget build(BuildContext context) {
    final light = LavkooLook.of(context).garden.sand;
    final isInTheBag = context.select<CartController, bool>((bag) =>
        bag.cartList.any((line) => line.productId == photo.product.id));

    return DecoratedBox(
      decoration: PaneDecoration(
        outline: const NicheOutline(foot: 20),
        fill: const LinearGradient(
            colors: [Color(0x00000000), Color(0x00000000)]),
        line: isInTheBag ? light : light.withValues(alpha: 0),
        lineWidth: _ring,
      ),
      child: AnimatedPadding(
        duration: LavkooMotion.of(context).duration * .6,
        padding: EdgeInsets.all(isInTheBag ? _ring + _air : 0),
        child: photo,
      ),
    );
  }
}

/// What the bag takes off, on a tag that hangs from the ribbon.
class _Saving extends StatelessWidget {
  const _Saving(this.saving);

  final int saving;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          LavkooPriceTag(LavkooSaving.written(saving), cord: 10),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 20, bottom: 5),
              child: Text(
                getTranslated('off_the_whole_set', context) ?? '',
                style: textMedium.copyWith(
                    fontSize: 14,
                    height: 1.4,
                    color: LavkooLook.of(context).garden.sandText),
              ),
            ),
          ),
        ]),
      );
}

/// What one of them is and costs, with the way into the bag.
class _InTheBox extends StatefulWidget {
  const _InTheBox(
    this.product, {
    super.key,
    required this.place,
    required this.photo,
    required this.shade,
    required this.onPick,
  });

  final Product product;
  final String place;
  final GlobalKey photo;
  final String? shade;
  final ValueChanged<String?> onPick;

  @override
  State<_InTheBox> createState() => _InTheBoxState();
}

class _InTheBoxState extends State<_InTheBox> with OrdersFromACard {
  @override
  Widget build(BuildContext context) => WayToProduct(
        widget.product,
        tag: WayToProduct.tagOf(widget.product, widget.place),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(child: ProductWords(widget.product)),
              const SizedBox(width: 8),
              FavouriteButtonWidget(
                  backgroundColor: LavkooLook.of(context).palette.surface,
                  productId: widget.product.id),
            ]),
            ProductShades(widget.product,
                picked: widget.shade,
                onPick: widget.onPick,
                onMore: () => order(widget.product,
                    photo: widget.photo, shade: widget.shade)),
            const SizedBox(height: 4),
            ProductPrice(widget.product,
                size: 19, photo: widget.photo, shade: widget.shade),
          ]),
        ),
      );
}

/// The ribbon around the box, tied in the middle.
class _Ribbon extends StatelessWidget {
  const _Ribbon();

  static const double height = 20;
  static const double _bow = 26;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return CustomPaint(
      size: const Size(double.infinity, height),
      painter: _RibbonPainter(
          bright: look.night.garden.sandBright,
          deep: look.garden.sand,
          shade: look.garden.shade),
    );
  }
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter(
      {required this.bright, required this.deep, required this.shade});

  final Color bright;
  final Color deep;
  final Color shade;

  @override
  void paint(Canvas canvas, Size size) {
    final band = Rect.fromLTWH(0, 3, size.width, 10);
    final middle = Offset(size.width / 2, band.center.dy);
    final cloth = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [bright, deep],
      ).createShader(
          Rect.fromCenter(center: middle, width: 80, height: _Ribbon._bow));
    canvas.drawRect(band, cloth);

    for (final side in const [-1.0, 1.0]) {
      final loop = Path()
        ..moveTo(middle.dx, middle.dy)
        ..cubicTo(middle.dx + side * 12, middle.dy - 22, middle.dx + side * 40,
            middle.dy - 20, middle.dx + side * 34, middle.dy - 2)
        ..cubicTo(middle.dx + side * 28, middle.dy + 9, middle.dx + side * 12,
            middle.dy + 6, middle.dx, middle.dy)
        ..close();
      final end = Path()
        ..moveTo(middle.dx, middle.dy)
        ..lineTo(middle.dx + side * 24, middle.dy + 20)
        ..lineTo(middle.dx + side * 16, middle.dy + 18)
        ..lineTo(middle.dx + side * 12, middle.dy + 24)
        ..close();
      canvas
        ..drawShadow(loop, shade, 2, false)
        ..drawPath(end, Paint()..color = deep)
        ..drawPath(loop, cloth)
        ..drawPath(
            loop,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1
              ..color = deep);
    }
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: middle, width: 13, height: 14),
            const Radius.circular(4)),
        Paint()..color = bright);
  }

  @override
  bool shouldRepaint(_RibbonPainter old) =>
      old.bright != bright || old.deep != deep || old.shade != shade;
}
