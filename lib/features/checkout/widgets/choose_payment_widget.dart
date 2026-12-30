import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_need.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/widgets/payment_choices.dart';
import 'package:syriapharmacy/features/checkout/widgets/payment_method_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// How the order is paid: the way that was chosen and what follows from it, or that one is still to be chosen.
class ChoosePaymentWidget extends StatelessWidget {
  final bool onlyDigital;

  /// What the order comes to when the customer opens the sheet; a coupon may have changed it since this was built.
  final ValueGetter<double> payableAmount;

  /// The customer has asked to go on without one.
  final bool isMissing;
  const ChoosePaymentWidget(
      {super.key,
      required this.onlyDigital,
      required this.payableAmount,
      this.isMissing = false});

  /// The chosen way to pay in the customer's words, or null while there is none.
  static String? wayOf(BuildContext context, CheckoutController checkout) {
    if (_gatewayOf(context, checkout) case final gateway?) {
      return gateway.additionalDatas?.gatewayTitle;
    }
    final way = _wayOf(context, checkout);
    return way == null ? null : getTranslated(way.title, context);
  }

  static PaymentMethods? _gatewayOf(
          BuildContext context, CheckoutController checkout) =>
      checkout.paymentMethodIndex == -1
          ? null
          : context
              .read<SplashController>()
              .configModel
              ?.checkoutPaymentMethods
              .elementAtOrNull(checkout.paymentMethodIndex);

  void _choose(BuildContext context) => showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PaymentMethodBottomSheetWidget(
          onlyDigital: onlyDigital, payableAmount: payableAmount()));

  @override
  Widget build(BuildContext context) =>
      Consumer3<CheckoutController, SplashController, ProfileController>(
          builder: (context, checkout, splash, _, __) {
        final gateway = _gatewayOf(context, checkout);
        final way = gateway == null ? _wayOf(context, checkout) : null;

        return LavkooNeed(
          icon: way?.icon ?? Icons.add_card_outlined,
          sign: gateway == null
              ? null
              : GatewaySign(gateway,
                  imagePath: splash.configModel?.paymentMethodImagePath),
          title: gateway?.additionalDatas?.gatewayTitle ??
              getTranslated(way?.title ?? 'add_payment_method', context)!,
          note: gateway == null
              ? way?.note
              : getTranslated('you_pay_on_the_next_page', context),
          isGiven: gateway != null || way != null,
          isMissing: isMissing,
          onTap: () => _choose(context),
        );
      });

  /// The chosen way that leads through no gateway, or null.
  static ({IconData icon, String title, String? note})? _wayOf(
      BuildContext context, CheckoutController checkout) {
    if (checkout.isCODChecked) {
      final change = checkout.cashChangesAmount ?? 0;
      return (
        icon: Icons.payments_outlined,
        title: 'cash_on_delivery',
        note: change > 0
            ? '${getTranslated('change_amount', context)}: '
                '${inOnePiece('${PriceConverter.amountToType(context, change)} ${PriceConverter.currencySymbolToShow(context) ?? ''}')}'
            : null,
      );
    }
    if (checkout.isOfflineChecked) {
      return (
        icon: Icons.receipt_long_outlined,
        title: 'offline_payment',
        note: getTranslated('transfer_details_come_next', context),
      );
    }
    if (checkout.isWalletChecked) {
      final balance = context.read<ProfileController>().balance;
      return (
        icon: Icons.account_balance_wallet_outlined,
        title: 'wallet_payment',
        note: balance == null
            ? null
            : '${getTranslated('your_current_balance', context)}: '
                '${inOnePiece(PriceConverter.convertPrice(context, balance))}',
      );
    }
    return null;
  }
}
