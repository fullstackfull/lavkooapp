import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_receipt.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/storefront/order_country_name.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The receipt of an order: what its total is made of, what has been paid of it and what is still open, and [child] at its foot.
class OrderAmountCalculation extends StatelessWidget {
  final double itemTotalAmount;
  final double discount;
  final double? eeDiscount;
  final double tax;
  final double shippingCost;
  final double referAndEarnDiscount;
  final OrderDetailsController orderProvider;

  /// What else is written on the paper, such as how it was paid.
  final Widget? child;

  const OrderAmountCalculation(
      {super.key,
      required this.itemTotalAmount,
      required this.discount,
      this.eeDiscount,
      required this.tax,
      required this.shippingCost,
      required this.orderProvider,
      required this.referAndEarnDiscount,
      this.child});

  bool get _isPos => orderProvider.orders!.orderType == 'POS';

  double get _total =>
      itemTotalAmount +
      shippingCost -
      referAndEarnDiscount -
      eeDiscount! -
      orderProvider.orders!.discountAmount! -
      discount +
      tax;

  @override
  Widget build(BuildContext context) {
    final order = orderProvider.orders!;
    final line = orderProvider.orderDetails![0];
    String words(String key) => getTranslated(key, context) ?? '';
    String price(double amount) => PriceConverter.convertOrderPrice(
        context, amount,
        market: orderProvider.orders!.market);

    return LavkooReceipt(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 18),
      title: words('billing_summery'),
      write: price,
      sums: [
        LavkooSum(words('sub_total'), itemTotalAmount),
        if (!_isPos) LavkooSum(words('shipping_fee'), shippingCost),
        if (discount > 0)
          LavkooSum(words('discount'), discount, isLess: true),
        if (_isPos && eeDiscount! > 0)
          LavkooSum(words('extra_discount'), eeDiscount!, isLess: true),
        if (order.discountAmount! > 0)
          LavkooSum(words('coupon_voucher'), order.discountAmount!,
              isLess: true),
        if (referAndEarnDiscount > 0)
          LavkooSum(words('referral_discount'), referAndEarnDiscount,
              isLess: true),
        if (tax > 0) LavkooSum(words('tax'), tax),
      ],
      total: LavkooSum(words('total_payable'), _total,
          note: order.taxModel == 'include' ? words('inc_vat_tax') : null),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (line.order?.editedStatus == 1) const _HasBeenChanged(),
        for (final sum in _paid(words)) LavkooSumLine(sum, write: price),
        if (OrderCountryName.of(context, order.market) case final country?)
          LavkooFact(words('country'), country),
        if (child case final child?) child,
      ]),
    );
  }

  /// What was paid of it; and what is open or goes back since the shop changed the order.
  List<LavkooSum> _paid(String Function(String key) words) {
    final order = orderProvider.orders!;
    final edit = orderProvider.orderDetails![0].latestEditHistory;
    final due = edit?.orderDueAmount ?? 0;
    final toReturn = edit?.orderReturnAmount ?? 0;

    return [
      if (due > 0) ...[
        LavkooSum(words('paid_amount'), _total - due),
        LavkooSum(words('due'), due),
      ],
      if (toReturn > 0) ...[
        LavkooSum(words('paid_amount'), _total - due + toReturn),
        LavkooSum(words('amount_to_return'), toReturn),
      ],
      if (_isPos) ...[
        LavkooSum(words('paid_amount'), order.paidAmount!),
        LavkooSum(words('change_amount'), order.paidAmount! - _total),
      ],
    ];
  }
}

class _HasBeenChanged extends StatelessWidget {
  const _HasBeenChanged();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
            getTranslated('total_bill_has_been_updated_after', context) ?? '',
            style: textRegular.copyWith(
                fontSize: 14,
                height: 1.5,
                color: LavkooLook.of(context).palette.warning)),
      );
}
