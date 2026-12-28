import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/cart/domain/models/cart_bill.dart';
import 'package:syriapharmacy/common/page/lavkoo_receipt.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

/// What the total of the basket is made of, as on a receipt.
class CartSums extends StatelessWidget {
  const CartSums({super.key, required this.bill});

  final CartBill bill;

  @override
  Widget build(BuildContext context) => LavkooReceipt(
        margin: const EdgeInsets.fromLTRB(
            LavkooPage.gutter, 6, LavkooPage.gutter, 20),
        title: getTranslated('order_summary', context),
        sums: [
          LavkooSum(getTranslated('sub_total', context)!,
              bill.amount + bill.discount),
          if (bill.discount > 0)
            LavkooSum(getTranslated('discount', context)!, bill.discount,
                isLess: true),
          if (bill.coupon > 0)
            LavkooSum(getTranslated('coupon_voucher', context)!, bill.coupon,
                isLess: true),
          if (bill.shipping > 0)
            LavkooSum(getTranslated('shipping_cost', context)!, bill.shipping),
          if (bill.freeDelivery > 0)
            LavkooSum(
                getTranslated('free_delivery', context)!, bill.freeDelivery,
                isLess: true),
          if (bill.tax > 0) LavkooSum(getTranslated('tax', context)!, bill.tax),
        ],
      );
}
