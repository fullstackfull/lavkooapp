import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/order_details/domain/models/order_details_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/order_refusal.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_shake.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_touch.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/features/checkout/domain/models/payment_options.dart';
import 'package:syriapharmacy/features/checkout/widgets/email_of_the_customer.dart';
import 'package:syriapharmacy/features/checkout/widgets/open_payment_notice.dart';
import 'package:syriapharmacy/features/checkout/widgets/payment_choices.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:flutter/services.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/widgets/wallet_payment_widget.dart';
import 'package:syriapharmacy/features/offline_payment/domain/models/offline_payment_model.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:provider/provider.dart';

/// Pays what is still open of an order that was changed: how much, for which order, and by which way. Its button says what will happen.
class OrderPaymentMethodBottomSheetWidget extends StatefulWidget {
  final String orderId;
  final double payableAmount;
  final bool onlyDigital;
  const OrderPaymentMethodBottomSheetWidget(
      {super.key,
      required this.onlyDigital,
      required this.orderId,
      required this.payableAmount});
  @override
  OrderPaymentMethodBottomSheetWidgetState createState() =>
      OrderPaymentMethodBottomSheetWidgetState();
}

class OrderPaymentMethodBottomSheetWidgetState
    extends State<OrderPaymentMethodBottomSheetWidget> {
  final TextEditingController changeAmountTextController =
      TextEditingController();
  final ConfigModel? configModel =
      Provider.of<SplashController>(Get.context!, listen: false).configModel;
  CheckoutController checkoutController =
      Provider.of<CheckoutController>(Get.context!, listen: false);

  /// Why it does not go on, said over the button until something else is chosen.
  String? _refusal;

  /// How often it was asked to go on without a way being chosen.
  int _timesMissed = 0;

  /// What the shop answered for this order; null where the market is not asked, and then the lists of the config stand.
  PaymentOptions? _ways;

  Future<void> _askHowToPay() async {
    final order = context.read<OrderDetailsController>();
    final PaymentOptions? ways =
        await checkoutController.waysOfAnOrder(widget.orderId);
    if (!mounted || ways == null) return;
    setState(() => _ways = ways);
    order.keepWhatIsStillOffered(ways);
  }

  Future<void> _seeTheOrderAgain(bool isPaid) async {
    if (!isPaid) return _askHowToPay();
    final order = context.read<OrderDetailsController>();
    await order.getOrderDetails(widget.orderId);
    await order.getOrderFromOrderId(widget.orderId);
    _close();
  }

  void _forgetRefusal() => setState(() => _refusal = null);

  @override
  void initState() {
    changeAmountTextController.text = PriceConverter.amountToType(
        context,
        Provider.of<CheckoutController>(context, listen: false)
            .cashChangesAmount);
    if ((configModel?.cashOnDelivery ?? false) &&
        !widget.onlyDigital &&
        !checkoutController.isCODChecked) {
      checkoutController.setOfflineChecked('cod', notify: false);
    }
    super.initState();
    _askHowToPay();
  }

  /// The way is written on the order: the order is seen again, with what is chosen on it.
  void _close() {
    if (mounted) Navigator.of(context).pop();
  }

  String? _balance(BuildContext context) =>
      switch (context.read<ProfileController>().balance) {
        final balance? => PriceConverter.convertPrice(context, balance),
        null => null,
      };

  /// What the button does with the way that is chosen.
  String _deed(OrderDetailsController order, String amount) {
    if (order.isCODChecked)
      return getTranslated('settle_at_the_door', context)!;
    if (order.isOfflineChecked) {
      return getTranslated('go_on_to_the_transfer', context)!;
    }
    if (order.isWalletChecked || order.paymentMethodIndex != -1) {
      return getTranslated('pay_this_much', context)!
          .replaceFirst('{amount}', inOnePiece(amount));
    }
    return getTranslated('proceed_text', context)!;
  }

  /// The way that is chosen for what is still owed, by its key.
  String? _wayOf(OrderDetailsController order) => order.isCODChecked
      ? PaymentOptions.cash
      : order.isWalletChecked
          ? PaymentOptions.wallet
          : order.isOfflineChecked
              ? PaymentOptions.transfer
              : order.paymentMethodIndex == -1
                  ? null
                  : order.selectedDigitalPaymentMethodName;

  @override
  Widget build(BuildContext context) {
    final ConfigModel? configModel =
        Provider.of<SplashController>(context, listen: false).configModel;

    return Consumer2<CheckoutController, OrderDetailsController>(
        builder: (context, checkoutController, orderDetailsController, _) {
      final offline = _ways?.lets(PaymentOptions.transfer) ?? true
          ? checkoutController.offlinePaymentModel?.offlineMethods ??
              const <OfflineMethods>[]
          : const <OfflineMethods>[];
      final takesCash = (configModel?.cashOnDelivery ?? false) &&
          !widget.onlyDigital &&
          (_ways?.lets(PaymentOptions.cash) ?? true);
      final takesWallet = configModel?.walletStatus == 1 &&
          Provider.of<AuthController>(context, listen: false).isLoggedIn() &&
          (_ways?.lets(PaymentOptions.wallet) ?? true);
      final online = _ways?.methods ??
          ((configModel?.digitalPayment ?? false)
              ? configModel?.offeredPaymentMethods ?? const <PaymentMethods>[]
              : const <PaymentMethods>[]);

      final amount = PriceConverter.convertOrderPrice(
          context, widget.payableAmount,
          market: orderDetailsController.orders?.market);

      return LavkooSheet(
        title: getTranslated('choose_payment_method', context),
        action: Column(mainAxisSize: MainAxisSize.min, children: [
          OrderRefusal(_refusal),
          CustomButton(
              isLoading: orderDetailsController.isLoading,
              buttonText: _deed(orderDetailsController, amount),
              onTap: () async {
                if (_ways?.isBeingPaid ?? false) {
                  LavkooTouch.error();
                  setState(() => _refusal = getTranslated(
                      'we_are_confirming_your_payment_do_not_pay_again',
                      context));
                  return;
                }
                if (!checkoutController.hasTheEmailFor(
                    _ways?.email, _wayOf(orderDetailsController))) {
                  LavkooTouch.error();
                  setState(() => _refusal =
                      getTranslated(checkoutController.emailFault!, context));
                  return;
                }
                if (orderDetailsController.isCODChecked) {
                  final answer = await orderDetailsController.duePaymentByCod(
                      int.parse(widget.orderId),
                      'cash_on_delivery',
                      changeAmountTextController.text);
                  if (answer.isSuccess) _close();
                } else if (orderDetailsController.paymentMethodIndex != -1) {
                  await orderDetailsController.duePaymentByDigitalPayment(
                      int.parse(widget.orderId),
                      orderDetailsController.selectedDigitalPaymentMethodName,
                      Provider.of<AuthController>(context, listen: false)
                          .getGuestToken(),
                      '',
                      paymentSeen: _ways?.seen);
                  if (mounted) await _askHowToPay();
                } else if (orderDetailsController.isWalletChecked &&
                    (Provider.of<ProfileController>(context, listen: false)
                                .balance ??
                            0) >=
                        widget.payableAmount) {
                  showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (context) {
                        return WalletPaymentWidget(
                            currentBalance: Provider.of<ProfileController>(
                                        context,
                                        listen: false)
                                    .balance ??
                                0,
                            orderAmount: widget.payableAmount,
                            onTap: () async {
                              Navigator.of(context).pop();

                              final answer = await orderDetailsController
                                  .duePaymentByWallet(
                                      int.parse(widget.orderId), 'wallet');
                              if (answer.isSuccess) _close();
                            });
                      });
                } else if (orderDetailsController.isWalletChecked &&
                    (Provider.of<ProfileController>(context, listen: false)
                                .balance ??
                            0) <
                        widget.payableAmount) {
                  LavkooTouch.error();
                  setState(() => _refusal = getTranslated(
                      'wallet_balance_is_insufficient_to_pay', context));
                } else if (orderDetailsController.isOfflineChecked) {
                  Navigator.of(context).pop();

                  RouterHelper.getOrderOfflinePaymentScreen(
                    payableAmount: orderDetailsController
                        .orderDetails![0].latestEditHistory!.orderDueAmount!,
                    callback: () {},
                    orderId: int.parse(orderDetailsController
                        .orderDetails![0].orderId
                        .toString()),
                  );
                } else {
                  LavkooTouch.error();
                  setState(() {
                    _timesMissed++;
                    _refusal = getTranslated('select_payment_method', context);
                  });
                }

                if ((configModel?.cashOnDelivery ?? false) &&
                    !widget.onlyDigital) {
                  checkoutController.updatePaymentSelection();
                }
              }),
        ]),
        child: (_ways?.isBeingPaid ?? false) && _ways?.openPayment != null
            ? OpenPaymentNotice(_ways!.openPayment!,
                orderId: widget.orderId,
                isOfThis: true,
                onDecided: _seeTheOrderAgain)
            : (_ways?.methods == null
                    ? _isPaymentMethodsAvailable(context, offline)
                    : takesCash ||
                        takesWallet ||
                        online.isNotEmpty ||
                        offline.isNotEmpty)
                ? LavkooShake(
                    refusals: _timesMissed,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          PaymentChoices(
                            amount: amount,
                            amountLabel: getTranslated('still_to_pay', context),
                            what: _Of(widget.orderId,
                                orderDetailsController.orderDetails),
                            onCash: takesCash
                                ? () {
                                    _forgetRefusal();
                                    orderDetailsController
                                        .setOfflineChecked('cod');
                                  }
                                : null,
                            isCash: orderDetailsController.isCODChecked,
                            cashDetails:
                                ChangeAmountField(changeAmountTextController),
                            onWallet: takesWallet
                                ? () {
                                    _forgetRefusal();
                                    orderDetailsController
                                        .setOfflineChecked('wallet');
                                  }
                                : null,
                            isWallet: orderDetailsController.isWalletChecked,
                            balance: _balance(context),
                            online: online.indexed.toList(),
                            inOrder:
                                _ways?.methods == null ? null : _ways!.inOrder,
                            imagePath: configModel?.paymentMethodImagePath,
                            chosenOnline:
                                orderDetailsController.paymentMethodIndex,
                            onOnline: (place, name) {
                              _forgetRefusal();
                              orderDetailsController
                                  .setDigitalPaymentMethodName(place, name);
                            },
                            offline: configModel?.offlinePayment != null
                                ? offline
                                : const [],
                            isOffline: orderDetailsController.isOfflineChecked,
                            onOffline: () {
                              _forgetRefusal();
                              orderDetailsController
                                  .setOfflineChecked('offline');
                              checkoutController.setOfflineChecked('offline');
                            },
                            chosenOffline: orderDetailsController
                                .offlineMethodSelectedIndex,
                            onOfflineMethod: (index) {
                              orderDetailsController
                                  .setOfflinePaymentMethodSelectedIndex(index,
                                      checkoutController.offlinePaymentModel);
                              checkoutController
                                  .setOfflinePaymentMethodSelectedIndex(index);
                            },
                          ),
                          EmailOfTheCustomer(_ways?.email,
                              way: _wayOf(orderDetailsController)),
                        ]))
                : const NoInternetOrDataScreenWidget(
                    message: 'no_payment_method_available_right_now'),
      );
    });
  }
}

/// The order it is paid for: its number, and the first of what is in it.
class _Of extends StatelessWidget {
  const _Of(this.order, this.lines);

  final String order;
  final List<OrderDetailsModel>? lines;

  static const int _most = 3;
  static const Size _niche = Size(32, 39);

  @override
  Widget build(BuildContext context) => Row(children: [
        for (final line in (lines ?? const <OrderDetailsModel>[]).take(_most))
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 6),
            child: LavkooNiche(
              width: _niche.width,
              height: _niche.height,
              child: CustomImageWidget(
                  image: line.productDetails?.thumbnailFullUrl?.path ?? '',
                  drawnWidth: _niche.width),
            ),
          ),
        const SizedBox(width: 2),
        Flexible(
          child: Text(
              '${getTranslated('order', context)} ${numbered(context, order)}',
              style: textRegular.copyWith(
                  fontSize: 14,
                  height: 1.3,
                  color: LavkooLook.of(context).night.garden.secondInk)),
        ),
      ]);
}

bool _isPaymentMethodsAvailable(
    BuildContext context, List<OfflineMethods>? offlineMethods) {
  final ConfigModel? configModel =
      Provider.of<SplashController>(context, listen: false).configModel;

  bool isCashOnDeliveryOn = configModel?.cashOnDelivery ?? false;
  bool isWalletOn = configModel?.walletStatus == 1 &&
      Provider.of<AuthController>(context, listen: false).isLoggedIn();
  bool isOnlinePaymentMethodsOn =
      configModel?.offeredPaymentMethods?.isNotEmpty ?? false;
  bool isOfflinePaymentMethodsOn = offlineMethods?.isNotEmpty ?? false;

  return isCashOnDeliveryOn ||
      isWalletOn ||
      isOnlinePaymentMethodsOn ||
      isOfflinePaymentMethodsOn;
}

/// What note the customer will pay with, so the courier brings its change.
class ChangeAmountField extends StatelessWidget {
  const ChangeAmountField(this.controller, {super.key});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final decimals = PriceConverter.decimalsToType(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CustomTextFieldWidget(
          controller: controller,
          inputType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(
                RegExp(r'^\d*\.?\d{0,' '$decimals' r'}')),
          ],
          labelText:
              '${getTranslated('change_amount', context)} (${PriceConverter.currencySymbolToShow(context) ?? ''})',
          hintText: getTranslated('amount', context),
        ),
        const SizedBox(height: 6),
        Text(getTranslated('insert_amount_if_you_need', context) ?? '',
            style: textRegular.copyWith(
                fontSize: 13.5,
                height: 1.5,
                color: LavkooLook.of(context).palette.mutedText)),
      ]),
    );
  }
}
