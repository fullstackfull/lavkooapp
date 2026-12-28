import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_product_card.dart';
import 'package:syriapharmacy/common/basewidget/product_shimmer_item_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_bones.dart';
import 'package:syriapharmacy/common/page/lavkoo_products.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

/// The products of a page on their way: as many beside each other, and as high, as they will be.
class ProductShimmer extends StatelessWidget {
  const ProductShimmer({super.key});

  static const double _edge = 16;
  static const double _gap = 10;
  static const int _rows = 3;

  @override
  Widget build(BuildContext context) {
    final columns = LavkooProducts.columnsOf(context);

    return LavkooBones(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: _edge),
        child: LayoutBuilder(builder: (context, box) {
          final width = (box.maxWidth - _gap * (columns - 1)) / columns;
          final height = LavkooProductCard.heightOf(
              context, LavkooLook.of(context), width);

          return Column(children: [
            for (var row = 0; row < _rows; row++)
              Padding(
                padding: const EdgeInsets.only(bottom: _gap),
                child: Row(children: [
                  for (var at = 0; at < columns; at++) ...[
                    if (at > 0) const SizedBox(width: _gap),
                    SizedBox(
                        width: width.floorToDouble(),
                        height: height,
                        child: const ProductShimmerItemWidget()),
                  ],
                ]),
              ),
          ]);
        }),
      ),
    );
  }
}
