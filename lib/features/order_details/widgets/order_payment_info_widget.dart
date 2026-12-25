import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/date_converter.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:provider/provider.dart';

class OrderPaymentInfoWidget extends StatelessWidget {
  const OrderPaymentInfoWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final orderProvider = context.watch<OrderDetailsController>();
    final order = orderProvider.orders!;
    final palette = LavkooLook.of(context).palette;
    final isPos = order.orderType == 'POS';
    final asksCode =
        context.read<SplashController>().configModel?.orderVerification == 1 &&
            !isPos;
    final change = order.bringChangeAmount ?? 0;

    return LavkooPanel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (asksCode) ...[
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
                color: palette.surfaceAlt,
                borderRadius: LavkooLook.of(context).innerCorners),
            child: Row(children: [
              Expanded(
                child: Text(
                    getTranslated('order_verification_code', context) ?? '',
                    style: textMedium.copyWith(
                        fontSize: 13, color: palette.mutedText)),
              ),
              SelectableText(order.verificationCode ?? '',
                  style: tajawalBlack.copyWith(
                      fontSize: 22, letterSpacing: 3, color: palette.text)),
            ]),
          ),
        ],
        LavkooFact(
            getTranslated('order_date_details', context) ?? '',
            DateConverter.localDateToIsoStringAMPMOrder(
                DateTime.parse(order.createdAt!))),
        LavkooFact(
            getTranslated('order_type', context) ?? '',
            getTranslated(isPos ? 'pos_order_small' : 'regular', context) ??
                ''),
        if (change > 0)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
                color: palette.surfaceAlt,
                borderRadius: LavkooLook.of(context).innerCorners),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(getTranslated('change_request', context) ?? '',
                    style:
                        textBold.copyWith(fontSize: 14, color: palette.text)),
                const SizedBox(height: 4),
                RichText(
                  textScaler: MediaQuery.textScalerOf(context),
                  text: TextSpan(
                    style: textRegular.copyWith(
                        fontSize: 14, height: 1.6, color: palette.text),
                    children: [
                      TextSpan(text: getTranslated('please_bring', context)),
                      TextSpan(
                          text:
                              '${PriceConverter.convertOrderPrice(context, order.bringChangeAmount ?? 0, market: orderProvider.orders?.market)} ',
                          style: textBold.copyWith(
                              fontSize: 14, color: palette.text)),
                      TextSpan(
                          text: getTranslated(
                              'in_change_when_making_the_delivery', context)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ]),
    );
  }
}
