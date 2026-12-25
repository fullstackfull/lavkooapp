import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:provider/provider.dart';

class DiscountTagWidget extends StatelessWidget {
  const DiscountTagWidget({
    super.key,
    required this.productModel,
    this.positionedTop = 10,
    this.positionedLeft = 0,
    this.positionedRight = 0,
  });

  final Product productModel;
  final double positionedTop;
  final double positionedLeft;
  final double positionedRight;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final bool isLtr =
        Provider.of<LocalizationController>(context, listen: false).isLtr;

    return Positioned(
        top: positionedTop,
        left: isLtr ? positionedLeft : null,
        right: !isLtr ? positionedRight : null,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
              color: look.palette.accent,
              borderRadius: BorderRadius.circular(99)),
          child: Center(
              child: Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              productModel.clearanceSale != null
                  ? PriceConverter.percentageCalculation(
                      context,
                      productModel.unitPrice,
                      productModel.clearanceSale?.discountAmount,
                      productModel.clearanceSale?.discountType)
                  : PriceConverter.percentageCalculation(
                      context,
                      productModel.unitPrice,
                      productModel.discount,
                      productModel.discountType),
              style: textBold.copyWith(
                  color: look.palette.onAccent, fontSize: 12.5),
              textAlign: TextAlign.center,
            ),
          )),
        ));
  }
}
