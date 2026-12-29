import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_receipt.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Paying out of the wallet: the bottle sinks to what will be left in it, over the sum that says so.
class WalletPaymentWidget extends StatelessWidget {
  final VoidCallback onTap;
  final double orderAmount;
  final double currentBalance;

  const WalletPaymentWidget(
      {super.key,
      required this.onTap,
      required this.orderAmount,
      required this.currentBalance});

  bool get _isEnough => currentBalance >= orderAmount;

  @override
  Widget build(BuildContext context) => LavkooSheet(
        title: getTranslated('wallet_payment', context),
        action: Row(children: [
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
                onTap: _isEnough ? onTap : null),
          ),
        ]),
        child: Column(children: [
          _Left(balance: currentBalance, amount: orderAmount),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
            child: Column(children: [
              LavkooSumLine(LavkooSum(
                  getTranslated('your_current_balance', context)!,
                  currentBalance)),
              LavkooSumLine(LavkooSum(
                  getTranslated('order_amount', context)!, orderAmount,
                  isLess: true, isSaved: false)),
            ]),
          ),
        ]),
      );
}

/// What stays in the wallet, or that it does not hold enough.
class _Left extends StatelessWidget {
  const _Left({required this.balance, required this.amount});

  final double balance;
  final double amount;

  static const double _bottle = 156;

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;
    final motion = LavkooMotion.of(context);
    final left = balance - amount;
    final isEnough = left >= 0;

    return LavkooStage(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsetsDirectional.fromSTEB(20, 14, 34, 14),
      light: const StageLight(at: .82, floor: .9, spread: .42, strength: .85),
      child: Row(children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                getTranslated(
                    isEnough ? 'remaining_balance' : 'insufficient_balance',
                    context)!,
                style: textBold.copyWith(
                    fontSize: isEnough ? 14 : 18,
                    height: 1.5,
                    color: isEnough
                        ? night.garden.sandBright
                        : night.palette.warning),
              ),
              if (isEnough)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: LavkooMoney(PriceConverter.convertPrice(context, left),
                      size: 33, color: night.palette.text),
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        TweenAnimationBuilder<double>(
          tween: Tween(
              begin: motion.distance > 0 ? 1 : null,
              end: isEnough && balance > 0 ? left / balance : 0),
          duration: motion.duration * 2.4,
          curve: motion.curve,
          builder: (context, level, _) => LavkooFilmStrip(
              LavkooFilm.bottleLevel,
              height: _bottle,
              level: level),
        ),
      ]),
    );
  }
}
