import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/coupon/widgets/coupon_item_widget.dart';
import 'package:syriapharmacy/features/coupon/domain/models/coupon_item_model.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// A coupon of one shop, on that shop's own page.
class ShopCouponItem extends StatelessWidget {
  final Coupons coupons;
  const ShopCouponItem({super.key, required this.coupons});

  @override
  Widget build(BuildContext context) => CouponTicket(
        coupon: coupons,
        title: switch (coupons.title?.trim()) {
          final name? when name.isNotEmpty => name,
          _ => getTranslated(coupons.couponType, context) ?? '',
        },
        notes: [
          // The sentence follows the language of the app; the amount alone is held left to right.
          '${getTranslated('minimum_purchase_amount', context)} \u2066${PriceConverter.convertPrice(context, coupons.minPurchase)}\u2069',
          if (DateTime.tryParse(coupons.expireDatePlanText ?? '')
              case final end?)
            '${getTranslated('available_till', context)} ${DateConverter.dayOf(end)}',
        ],
      );
}
