import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/orders_from_a_card.dart';
import 'package:syriapharmacy/common/basewidget/product_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_price_tag.dart';
import 'package:syriapharmacy/common/page/lavkoo_shelf.dart';
import 'package:syriapharmacy/common/page/product_told.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/features/shop/domain/models/shop_navigation_model.dart';

/// What a shop clears, on one long board that slides under the finger. From the board under each thing hangs a tag with how much is taken
/// off it.
class TaggedShelf extends StatelessWidget {
  const TaggedShelf(
      {super.key, required this.products, required this.place, this.seller});

  final List<Product> products;

  /// Names the page, see [ProductPhoto.place].
  final String place;
  final SellerNavigationModel? seller;

  static const double _high = 164;
  static const double _gutter = 20;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Stack(children: [
          const Positioned(
            left: 0,
            right: 0,
            top: _high - LavkooBoard.height + LavkooBoard.top,
            child: LavkooBoard(),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: _gutter),
            child: IntrinsicHeight(
              child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (at, product) in products.indexed)
                      Padding(
                        padding:
                            EdgeInsetsDirectional.only(start: at > 0 ? 18 : 0),
                        child: _Tagged(
                            key: ValueKey(product.id),
                            product: product,
                            place: place,
                            seller: seller),
                      ),
                  ]),
            ),
          ),
        ]),
      );
}

class _Tagged extends StatefulWidget {
  const _Tagged(
      {super.key,
      required this.product,
      required this.place,
      required this.seller});

  final Product product;
  final String place;
  final SellerNavigationModel? seller;

  @override
  State<_Tagged> createState() => _TaggedState();
}

class _TaggedState extends State<_Tagged> {
  final GlobalKey _photo = GlobalKey();

  static const double _wide = 138;

  /// From the line things stand on to the front of the board, where the tag is tied.
  static const double _toTheFront = 5;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final saving = ProductWidget.savingOf(product);

    return SizedBox(
      width: _wide,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          height: TaggedShelf._high,
          width: _wide,
          child: ProductPhoto(product,
              photo: _photo,
              place: '${widget.place}-cleared',
              seller: widget.seller),
        ),
        const SizedBox(height: _toTheFront),
        if (saving != null)
          Center(child: LavkooPriceTag(saving))
        else
          const SizedBox(height: LavkooBoard.height),
        const SizedBox(height: 6),
        ProductWords(product, hasRating: false),
        const Spacer(),
        const SizedBox(height: 4),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: ProductPrice(product, size: 19, hasSaving: false)),
          if (!ProductWidget.isSoldOut(product))
            OrderRoundButton(product: product, photo: _photo),
        ]),
      ]),
    );
  }
}
