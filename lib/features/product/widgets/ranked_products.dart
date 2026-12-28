import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/orders_from_a_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/product/widgets/rank_number.dart';
import 'package:syriapharmacy/features/shop/domain/models/shop_navigation_model.dart';

/// Products in the order of what they sell, each before the number of its place. For lists the shop's server puts in that order itself.
class RankedProducts extends StatelessWidget {
  const RankedProducts(
      {super.key, required this.products, required this.place, this.seller});

  final List<Product> products;

  /// Names the page, see [ProductPhoto.place].
  final String place;
  final SellerNavigationModel? seller;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: LavkooPage.gutter),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            for (final (at, product) in products.indexed)
              Padding(
                padding: EdgeInsetsDirectional.only(start: at > 0 ? 18 : 0),
                child: _Ranked(
                    key: ValueKey(product.id),
                    product: product,
                    rank: at + 1,
                    place: place,
                    seller: seller),
              ),
          ]),
        ),
      );
}

class _Ranked extends StatefulWidget {
  const _Ranked(
      {super.key,
      required this.product,
      required this.rank,
      required this.place,
      required this.seller});

  final Product product;
  final int rank;
  final String place;
  final SellerNavigationModel? seller;

  @override
  State<_Ranked> createState() => _RankedState();
}

class _RankedState extends State<_Ranked> {
  final GlobalKey _photo = GlobalKey();

  static const double _niche = 128;
  static const double _nicheHigh = 158;

  /// How much of the number is seen beside the photograph.
  static const double _numberSeen = 44;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: _niche + _numberSeen,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(
            height: _nicheHigh,
            child: Stack(children: [
              PositionedDirectional(
                start: 0,
                bottom: 0,
                child: RankNumber(widget.rank, size: 104),
              ),
              PositionedDirectional(
                end: 0,
                top: 0,
                bottom: 0,
                width: _niche,
                child: ProductPhoto(widget.product,
                    photo: _photo,
                    place: '${widget.place}-ranked',
                    seller: widget.seller),
              ),
            ]),
          ),
          const SizedBox(height: 10),
          ProductWords(widget.product, hasRating: false),
          const Spacer(),
          const SizedBox(height: 6),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(child: ProductPrice(widget.product, size: 19)),
            if (!ProductWidget.isSoldOut(widget.product))
              OrderRoundButton(product: widget.product, photo: _photo),
          ]),
        ]),
      );
}
