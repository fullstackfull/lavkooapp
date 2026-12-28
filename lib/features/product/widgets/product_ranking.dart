import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/orders_from_a_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/features/dynamic_theme/widgets/product_signs.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product/widgets/rank_number.dart';
import 'package:syriapharmacy/features/product_details/widgets/favourite_button_widget.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';

/// Products in the order the shop ranks them, each with the number of its place: the first on a stage of its own, and the others under it
/// line by line, as in any chart. For lists the server puts in that order itself.
class ProductRanking extends StatelessWidget {
  const ProductRanking(
      {super.key, required this.products, required this.place});

  final List<Product> products;

  /// Names the page, see [ProductPhoto.place].
  final String place;

  @override
  Widget build(BuildContext context) => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: LavkooPage.gutter),
        sliver: SliverList.builder(
          itemCount: products.length,
          itemBuilder: (context, at) => at == 0
              ? _First(products[at],
                  key: ValueKey(products[at].id), place: place)
              : _Ranked(products[at],
                  key: ValueKey(products[at].id), rank: at + 1, place: place),
        ),
      );
}

class _First extends StatefulWidget {
  const _First(this.product, {super.key, required this.place});

  final Product product;
  final String place;

  @override
  State<_First> createState() => _FirstState();
}

class _FirstState extends State<_First> {
  final GlobalKey _photo = GlobalKey();

  static const double _high = 226;
  static const double _photoWide = 168;

  @override
  Widget build(BuildContext context) => LavkooStage(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
        light: const StageLight(at: .7, floor: .9, spread: .9),
        child: Builder(builder: (context) {
          final product = widget.product;
          final place = '${widget.place}-ranking';

          return WayToProduct(product,
              tag: WayToProduct.tagOf(product, place),
              child: Column(children: [
                SizedBox(
                  height: _high,
                  child: Stack(children: [
                    PositionedDirectional(
                      start: 4,
                      bottom: -22,
                      child: RankNumber(1, size: 210),
                    ),
                    PositionedDirectional(
                      end: 0,
                      top: 0,
                      bottom: 0,
                      width: _photoWide,
                      child: ProductPhoto(product, photo: _photo, place: place),
                    ),
                  ]),
                ),
                const SizedBox(height: 16),
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ProductWords(product, size: 18),
                        const SizedBox(height: 6),
                        ProductPrice(product, size: 26),
                      ],
                    ),
                  ),
                  if (!ProductWidget.isSoldOut(product))
                    OrderRoundButton(product: product, photo: _photo),
                ]),
              ]));
        }),
      );
}

class _Ranked extends StatefulWidget {
  const _Ranked(this.product,
      {super.key, required this.rank, required this.place});

  final Product product;
  final int rank;
  final String place;

  @override
  State<_Ranked> createState() => _RankedState();
}

class _RankedState extends State<_Ranked> {
  final GlobalKey _photo = GlobalKey();

  static const double _numberWide = 58;
  static const Size _photoSize = Size(88, 104);

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final product = widget.product;
    final place = '${widget.place}-ranking';

    return WayToProduct(product,
        tag: WayToProduct.tagOf(product, place),
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: look.garden.line)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(children: [
              SizedBox(
                width: _numberWide,
                child: Padding(
                  padding: const EdgeInsetsDirectional.only(end: 10),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: RankNumber(widget.rank, size: 44),
                  ),
                ),
              ),
              SizedBox.fromSize(
                size: _photoSize,
                child: ProductPhoto(product,
                    photo: _photo,
                    place: place,
                    outline: RoundOutline.all(16),
                    hasSigns: false,
                    heart: const SizedBox.shrink()),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ProductWords(product, maxLines: 3),
                    const SizedBox(height: 4),
                    ProductPrice(product, size: 19),
                    if (ProductSigns.of(context, look, product)
                        case final signs?)
                      signs,
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(mainAxisSize: MainAxisSize.min, children: [
                FavouriteButtonWidget(
                    backgroundColor: look.palette.surface,
                    productId: product.id),
                if (!ProductWidget.isSoldOut(product))
                  OrderRoundButton(product: product, photo: _photo),
              ]),
            ]),
          ),
        ));
  }
}
