import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/checkout/widgets/payment_method_bottom_sheet_widget.dart';
import 'package:provider/provider.dart';

class ChoosePaymentWidget extends StatelessWidget {
  final bool onlyDigital;

  /// What the order comes to when the customer opens the sheet; a coupon may have changed it since this was built.
  final ValueGetter<double> payableAmount;
  const ChoosePaymentWidget(
      {super.key, required this.onlyDigital, required this.payableAmount});

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    void choose() => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => PaymentMethodBottomSheetWidget(
            onlyDigital: onlyDigital, payableAmount: payableAmount()));

    return Consumer2<CheckoutController, SplashController>(
        builder: (context, checkout, splash, _) {
      final config = splash.configModel;
      final gateway = checkout.paymentMethodIndex != -1
          ? config!.checkoutPaymentMethods[checkout.paymentMethodIndex]
          : null;
      final (icon, title) = checkout.isCODChecked
          ? (Icons.payments_outlined, 'cash_on_delivery')
          : checkout.isOfflineChecked
              ? (Icons.receipt_long_outlined, 'offline_payment')
              : checkout.isWalletChecked
                  ? (Icons.account_balance_wallet_outlined, 'wallet_payment')
                  : (Icons.add_circle_outline_rounded, 'add_payment_method');
      final isChosen = gateway != null ||
          checkout.isCODChecked ||
          checkout.isOfflineChecked ||
          checkout.isWalletChecked;

      return LavkooPanel(
        title: getTranslated('payment_method', context),
        padding: EdgeInsets.zero,
        child: LavkooRow(
          icon: gateway == null ? icon : null,
          picture: gateway == null
              ? null
              : Container(
                  color: Colors.white,
                  child: CustomImageWidget(
                      image:
                          '${config?.paymentMethodImagePath}/${gateway.additionalDatas?.gatewayImage ?? ''}',
                      fit: BoxFit.contain),
                ),
          title: gateway?.additionalDatas?.gatewayTitle ??
              getTranslated(title, context)!,
          trailing: isChosen
              ? Text(getTranslated('change', context)!,
                  style:
                      textBold.copyWith(fontSize: 13.5, color: palette.primary))
              : null,
          onTap: choose,
        ),
      );
    });
  }
}
