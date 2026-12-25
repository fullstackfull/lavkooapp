import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_directionality_widget.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/helper/product_helper.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What a product costs, from its cheapest kind to its dearest, and next to it what it cost before and how much less that is.
class ProductPrice extends StatelessWidget {
  const ProductPrice({super.key, required this.product, this.size = 26});

  final ProductDetailsModel product;
  final double size;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final range = ProductHelper.getProductPriceRange(product);
    final clearance = product.clearanceSale;
    final isCleared = (clearance?.discountAmount ?? 0) > 0;
    final discount = isCleared ? clearance?.discountAmount : product.discount;
    final discountType =
        isCleared ? clearance?.discountType : product.discountType;
    final isLess = (discount ?? 0) > 0;

    String now(double? price) => PriceConverter.convertPrice(context, price,
        discount: discount, discountType: discountType);
    String before(double? price) => PriceConverter.convertPrice(context, price);

    return Wrap(
        spacing: 10,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          CustomDirectionalityWidget(
            child: Text(
                '${range.start != null ? now(range.start) : ''}'
                '${range.end != null ? ' - ${now(range.end)}' : ''}',
                style: robotoBold.copyWith(
                    fontSize: size, height: 1.25, color: palette.primary)),
          ),
          if (isLess) ...[
            CustomDirectionalityWidget(
              child: Text(
                  '${before(range.start)}'
                  '${range.end != null ? ' - ${before(range.end)}' : ''}',
                  style: textRegular.copyWith(
                      fontSize: size * .55 + 1,
                      color: palette.mutedText,
                      decoration: TextDecoration.lineThrough,
                      decorationColor: palette.mutedText)),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: palette.accent, borderRadius: look.innerCorners),
              child: Text(
                  PriceConverter.percentageCalculation(
                      context, product.unitPrice, discount, discountType),
                  textDirection: TextDirection.ltr,
                  style:
                      textBold.copyWith(fontSize: 13, color: palette.onAccent)),
            ),
          ],
        ]);
  }
}
