import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/storefront/order_country_name.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/amount_widget.dart';

class OrderAmountCalculation extends StatelessWidget {
  final double itemTotalAmount;
  final double discount;
  final double? eeDiscount;
  final double tax;
  final double shippingCost;
  final double referAndEarnDiscount;
  final OrderDetailsController orderProvider;
  const OrderAmountCalculation(
      {super.key,
      required this.itemTotalAmount,
      required this.discount,
      this.eeDiscount,
      required this.tax,
      required this.shippingCost,
      required this.orderProvider,
      required this.referAndEarnDiscount});

  String _price(BuildContext context, double? amount) =>
      PriceConverter.convertOrderPrice(context, amount,
          market: orderProvider.orders!.market);

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final order = orderProvider.orders!;
    final line = orderProvider.orderDetails![0];
    final edit = line.latestEditHistory;
    final countryName = OrderCountryName.of(context, order.market);
    final isPos = order.orderType == 'POS';
    final isPaid = edit?.orderDuePaymentStatus == 'paid';
    final due = edit?.orderDueAmount ?? 0;
    final toReturn = edit?.orderReturnAmount ?? 0;
    final total = itemTotalAmount +
        shippingCost -
        referAndEarnDiscount -
        eeDiscount! -
        order.discountAmount! -
        discount +
        tax;

    return LavkooPanel(
      title: getTranslated('billing_summery', context),
      icon: Icons.receipt_long_rounded,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (line.order?.editedStatus == 1)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
                color: palette.surfaceAlt,
                borderRadius: LavkooLook.of(context).innerCorners),
            child: Text(
                getTranslated('total_bill_has_been_updated_after', context) ??
                    '',
                style: textRegular.copyWith(
                    fontSize: 13, height: 1.5, color: palette.text)),
          ),
        if (countryName != null)
          AmountWidget(
              title: getTranslated('country', context), amount: countryName),
        AmountWidget(
            title: getTranslated('sub_total', context),
            amount: _price(context, itemTotalAmount)),
        if (!isPos)
          AmountWidget(
              title: getTranslated('shipping_fee', context),
              amount: _price(context, shippingCost)),
        AmountWidget(
            title: getTranslated('discount', context),
            amount: _price(context, discount)),
        if (isPos)
          AmountWidget(
              title: getTranslated('extra_discount', context),
              amount: _price(context, eeDiscount)),
        AmountWidget(
            title: getTranslated('coupon_voucher', context),
            amount: _price(context, order.discountAmount)),
        if (tax > 0)
          AmountWidget(
              title: getTranslated('tax', context),
              amount: _price(context, tax)),
        if (referAndEarnDiscount > 0)
          AmountWidget(
              title: getTranslated('referral_discount', context),
              amount: _price(context, referAndEarnDiscount)),
        Divider(height: 20, thickness: .8, color: palette.border),
        AmountWidget(
            isTitleBlack: true,
            fontSize: 17,
            title:
                '${getTranslated('total_payable', context)} ${order.taxModel == 'include' ? getTranslated('inc_vat_tax', context) : ''}',
            amount: _price(context, total)),
        if (due > 0) ...[
          AmountWidget(
              isTitleBlack: true,
              title: '${getTranslated('paid_amount', context)}',
              amount: _price(context, total - due)),
          AmountWidget(
              isTitleBlack: true,
              isPaid: isPaid,
              title: '${getTranslated('due', context)}',
              titleStyle: textBold.copyWith(
                  fontSize: 15, color: isPaid ? palette.text : palette.error),
              amountStyle: tajawalHeavy.copyWith(
                  fontSize: 16,
                  color: isPaid ? palette.primary : palette.error),
              amount: _price(context, due)),
        ],
        if (toReturn > 0) ...[
          AmountWidget(
              isTitleBlack: true,
              title: '${getTranslated('paid_amount', context)}',
              amount: _price(context, total - due + toReturn)),
          AmountWidget(
              isTitleBlack: true,
              isReturned: edit?.orderReturnPaymentStatus == 'returned',
              title: '${getTranslated('amount_to_return', context)}',
              amount: _price(context, toReturn)),
        ],
        if (isPos) ...[
          AmountWidget(
              isTitleBlack: true,
              title: getTranslated('paid_amount', context),
              amount: _price(context, order.paidAmount)),
          AmountWidget(
              isTitleBlack: true,
              title: getTranslated('change_amount', context),
              amount: _price(
                  context,
                  order.paidAmount! -
                      PriceConverter.workedOutOrderAmount(
                          context,
                          itemTotalAmount +
                              shippingCost -
                              eeDiscount! -
                              order.discountAmount! -
                              discount +
                              tax,
                          market: orderProvider.orders!.market))),
        ],
      ]),
    );
  }
}
