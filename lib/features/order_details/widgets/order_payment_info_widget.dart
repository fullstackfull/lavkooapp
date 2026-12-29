import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// When and how the order was given, and the change the courier was asked to bring.
class OrderPaymentInfoWidget extends StatelessWidget {
  const OrderPaymentInfoWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderDetailsController>();
    final order = orderProvider.orders!;
    final isPos = order.orderType == 'POS';

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      LavkooFact(
          getTranslated('order_date_details', context) ?? '',
          DateConverter.localDateToIsoStringAMPMOrder(
              DateTime.parse(order.createdAt!))),
      LavkooFact(getTranslated('order_type', context) ?? '',
          getTranslated(isPos ? 'pos_order_small' : 'regular', context) ?? ''),
      if ((order.bringChangeAmount ?? 0) > 0)
        _ChangeToBring(PriceConverter.convertOrderPrice(
            context, order.bringChangeAmount ?? 0,
            market: orderProvider.orders?.market)),
    ]);
  }
}

class _ChangeToBring extends StatelessWidget {
  const _ChangeToBring(this.amount);

  final String amount;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final style = textRegular.copyWith(
        fontSize: 14, height: 1.6, color: look.palette.text);

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: look.palette.surfaceAlt, borderRadius: look.innerCorners),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(getTranslated('change_request', context) ?? '',
            style: textBold.copyWith(fontSize: 14, color: look.palette.text)),
        const SizedBox(height: 4),
        Text.rich(TextSpan(style: style, children: [
          TextSpan(text: getTranslated('please_bring', context)),
          TextSpan(
              text: '${inOnePiece(amount)} ',
              style: textBold.copyWith(fontSize: 14)),
          TextSpan(
              text:
                  getTranslated('in_change_when_making_the_delivery', context)),
        ])),
      ]),
    );
  }
}
