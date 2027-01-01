import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/cart/controllers/cart_controller.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/domain/models/payment_options.dart';
import 'package:syriapharmacy/features/checkout/widgets/open_payment_notice.dart';
import 'package:syriapharmacy/features/checkout/widgets/payment_choices.dart';
import 'package:syriapharmacy/features/checkout/widgets/plans_to_choose.dart';
import 'package:syriapharmacy/features/offline_payment/domain/models/offline_payment_model.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_payment_bottomsheet_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

/// The ways the shop lets this order be paid today, with what follows from the chosen one. It stands in the sheet that asks for a way to
/// pay and, where an order is made on one page, in that page.
class WaysToPay extends StatelessWidget {
  const WaysToPay({
    super.key,
    required this.onlyDigital,
    required this.payableAmount,
    required this.change,
    required this.whenNone,
    this.saysTheAmount = true,
  });

  final bool onlyDigital;

  /// What the order comes to, in the money the app's prices are in: a way of paying later is for orders of certain amounts alone.
  final double payableAmount;

  /// The note a customer who pays at the door wants change for.
  final TextEditingController change;

  /// What is said where the shop offers no way at all.
  final Widget whenNone;

  /// Whether the amount stands over the ways; a page that ends in it says it once.
  final bool saysTheAmount;

  /// Whether the shop takes cash for an order. Nothing is handed over at the door for one that ships nothing.
  static bool takesCash(ConfigModel? config, {required bool onlyDigital}) =>
      (config?.cashOnDelivery ?? false) &&
      !onlyDigital &&
      config!.letsTheBasketPayBy(PaymentOptions.cash);

  String? _balance(BuildContext context) {
    final balance = Provider.of<ProfileController>(context).balance;
    return balance == null
        ? null
        : '${getTranslated('your_current_balance', context)}: '
            '${inOnePiece(PriceConverter.convertPrice(context, balance))}';
  }

  /// The places in [ConfigModel.checkoutPaymentMethods] of what an order of this amount may be paid with online: every gateway, and of the ways of
  /// paying later the ones that take it. Places, because the choice is kept as one.
  static List<int> onlineFor(BuildContext context, double payableAmount) {
    final methods = Provider.of<SplashController>(context, listen: false)
            .configModel
            ?.checkoutPaymentMethods ??
        const <PaymentMethods>[];

    return <int>[
      for (final (int place, PaymentMethods method) in methods.indexed)
        if (method is! PayLaterMethod ||
            method.takes(PriceConverter.amountIn(context, payableAmount,
                currencyCode: method.currency)))
          place,
    ];
  }

  /// What was paid for is no longer in the basket, so the basket is read before the shop is asked.
  Future<void> _askAnew(BuildContext context, bool isPaid) async {
    final CheckoutController checkout = context.read<CheckoutController>();
    if (isPaid) {
      await context.read<CartController>().getCartData(context, reload: false);
    }
    await checkout.askHowToPay();
  }

  @override
  Widget build(BuildContext context) {
    final config =
        Provider.of<SplashController>(context, listen: false).configModel;
    final isLoggedIn =
        Provider.of<AuthController>(context, listen: false).isLoggedIn();
    final checkout = Provider.of<CheckoutController>(context);
    final takesCash = WaysToPay.takesCash(config, onlyDigital: onlyDigital);
    final hasWallet = config?.walletStatus == 1 &&
        isLoggedIn &&
        config!.letsTheBasketPayBy(PaymentOptions.wallet);
    final online = [
      if (config?.digitalPayment ?? false)
        for (final place in onlineFor(context, payableAmount))
          (place, config!.checkoutPaymentMethods[place]),
    ];
    final offline = config?.offlinePayment == null ||
            !config!.letsTheBasketPayBy(PaymentOptions.transfer)
        ? const <OfflineMethods>[]
        : checkout.offlinePaymentModel?.offlineMethods ??
            const <OfflineMethods>[];

    final options = config?.waysOfTheBasket;
    if (options != null && options.isBeingPaid && options.openPayment != null) {
      return OpenPaymentNotice(options.openPayment!,
          isOfThis: true, onDecided: (isPaid) => _askAnew(context, isPaid));
    }

    if (!takesCash && !hasWallet && online.isEmpty && offline.isEmpty) {
      return whenNone;
    }

    final choices = PaymentChoices(
      amount: saysTheAmount
          ? PriceConverter.convertPrice(context, payableAmount)
          : null,
      balance: _balance(context),
      onCash: takesCash ? () => checkout.setOfflineChecked('cod') : null,
      isCash: checkout.isCODChecked,
      cashDetails: ChangeAmountField(change),
      onWallet: hasWallet ? () => checkout.setOfflineChecked('wallet') : null,
      isWallet: checkout.isWalletChecked,
      online: online,
      imagePath: config?.paymentMethodImagePath,
      chosenOnline: checkout.paymentMethodIndex,
      onOnline: checkout.setDigitalPaymentMethodName,
      underTheChosen: const PlansToChoose(),
      offline: offline,
      isOffline: checkout.isOfflineChecked,
      onOffline: () => checkout.setOfflineChecked('offline'),
      chosenOffline: checkout.offlineMethodSelectedIndex,
      onOfflineMethod: checkout.setOfflinePaymentMethodSelectedIndex,
      inOrder: options?.methods == null ? null : options!.inOrder,
    );

    return options?.openPayment == null
        ? choices
        : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            OpenPaymentNotice(options!.openPayment!,
                isOfThis: false,
                onDecided: (isPaid) => _askAnew(context, isPaid)),
            choices,
          ]);
  }
}
