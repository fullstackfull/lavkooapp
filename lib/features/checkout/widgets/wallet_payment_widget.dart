import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/amount_widget.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';

class WalletPaymentWidget extends StatelessWidget {
  final double rotateAngle;
  final Function()? onTap;
  final double orderAmount;
  final double currentBalance;

  const WalletPaymentWidget(
      {super.key,
      this.rotateAngle = 0,
      required this.onTap,
      required this.orderAmount,
      required this.currentBalance});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return Dialog(
      backgroundColor: palette.surface,
      shape: RoundedRectangleBorder(borderRadius: look.cardCorners),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.account_balance_wallet_outlined,
                  size: 40, color: palette.primary),
              const SizedBox(height: 10),
              Text(getTranslated('wallet_payment', context)!,
                  textAlign: TextAlign.center,
                  style:
                      tajawalBlack.copyWith(fontSize: 19, color: palette.text)),
              const SizedBox(height: 14),
              AmountWidget(
                  title: getTranslated('your_current_balance', context),
                  amount: PriceConverter.convertPrice(context, currentBalance)),
              AmountWidget(
                  title: getTranslated('order_amount', context),
                  amount:
                      '− ${PriceConverter.convertPrice(context, orderAmount)}'),
              Divider(height: 18, color: palette.border),
              AmountWidget(
                  isTitleBlack: true,
                  title: getTranslated('remaining_balance', context),
                  amount: PriceConverter.convertPrice(
                      context, currentBalance - orderAmount),
                  amountStyle: tajawalHeavy.copyWith(
                      fontSize: 16,
                      color: currentBalance < orderAmount
                          ? palette.error
                          : palette.text)),
              const SizedBox(height: 18),
              Row(children: [
                Expanded(
                  child: CustomButton(
                      isBorder: true,
                      buttonText: getTranslated('cancel', context),
                      onTap: () => Navigator.of(context).pop()),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomButton(
                      buttonText: getTranslated('pay_now', context),
                      onTap: onTap),
                ),
              ]),
            ]),
      ),
    );
  }
}
