import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/orders_from_a_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/light_on_the_floor.dart';

/// What is sold in a deal, two and two on ledges under its candle. The light grows weaker from ledge to ledge.
class CandleLitProducts extends StatelessWidget {
  const CandleLitProducts(
      {super.key, required this.products, required this.place});

  final List<Product> products;

  /// Names the page, see [ProductPhoto.place].
  final String place;

  /// The same while they are on their way.
  static Widget bones() => const _Bones();

  static const double _least = 200;
  static const double _gap = 14;

  /// How much of the light is lost from one ledge to the next, and what is never lost.
  static const double _fades = .16;
  static const double _dimmest = .3;

  @override
  Widget build(BuildContext context) => SliverLayoutBuilder(
        builder: (context, room) {
          final width = room.crossAxisExtent - 2 * LavkooPage.gutter;
          final columns = math.max(2, (width + _gap) ~/ (_least + _gap));

          return SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: LavkooPage.gutter),
            sliver: SliverList.separated(
              itemCount: (products.length / columns).ceil(),
              separatorBuilder: (_, __) => const SizedBox(height: 26),
              itemBuilder: (context, row) => IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var column = 0; column < columns; column++) ...[
                      if (column > 0) const SizedBox(width: _gap),
                      Expanded(
                        child: switch (row * columns + column) {
                          final at when at < products.length => _Lit(
                              key: ValueKey(products[at].id),
                              product: products[at],
                              place: place,
                              light: math.max(_dimmest, 1 - row * _fades)),
                          _ => const SizedBox.shrink(),
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      );
}

class _Bones extends StatelessWidget {
  const _Bones();

  static const Widget _thing = Column(children: [
    Padding(
      padding: EdgeInsets.symmetric(horizontal: _LitState._air),
      child: AspectRatio(
        aspectRatio: _LitState._aspect,
        child: LavkooBone(outline: NicheOutline()),
      ),
    ),
    LavkooBone(height: 3),
    SizedBox(height: 20),
    LavkooBone(width: 110, height: 13),
    SizedBox(height: 10),
    LavkooBone(width: 74, height: 18),
  ]);

  @override
  Widget build(BuildContext context) => LavkooBones(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: LavkooPage.gutter),
          child: Column(children: [
            for (var row = 0; row < 2; row++)
              const Padding(
                padding: EdgeInsets.only(bottom: 26),
                child: Row(spacing: CandleLitProducts._gap, children: [
                  Expanded(child: _thing),
                  Expanded(child: _thing),
                ]),
              ),
          ]),
        ),
      );
}

class _Lit extends StatefulWidget {
  const _Lit(
      {super.key,
      required this.product,
      required this.place,
      required this.light});

  final Product product;
  final String place;
  final double light;

  @override
  State<_Lit> createState() => _LitState();
}

class _LitState extends State<_Lit> {
  final GlobalKey _photo = GlobalKey();

  static const double _aspect = .84;
  static const double _air = 12;

  /// How far the way into the bag stands up into the photograph.
  static const double _overTheFoot = 22;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final product = widget.product;
    final place = '${widget.place}-lit';

    return WayToProduct(product,
        tag: WayToProduct.tagOf(product, place),
        child: Column(children: [
          Stack(alignment: Alignment.bottomCenter, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(_air, 0, _air, _overTheFoot),
              child: AspectRatio(
                aspectRatio: _aspect,
                child: ProductPhoto(product,
                    photo: _photo, place: place, foot: _overTheFoot),
              ),
            ),
            Positioned(
              left: _air,
              right: _air,
              bottom: 0,
              child: LightOnTheFloor(strength: widget.light),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 20,
              height: 3,
              child: ColoredBox(
                  color: look.garden.sand
                      .withValues(alpha: .35 + .5 * widget.light)),
            ),
            if (!ProductWidget.isSoldOut(product))
              OrderRoundButton(product: product, photo: _photo),
          ]),
          const SizedBox(height: 8),
          ProductWords(product, isCentred: true),
          const Spacer(),
          const SizedBox(height: 8),
          ProductPrice(product, size: 21, isCentred: true),
        ]));
  }
}
