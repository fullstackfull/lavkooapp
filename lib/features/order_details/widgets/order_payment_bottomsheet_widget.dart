import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/checkout/widgets/payment_choices.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:flutter/services.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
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
  }

  /// The way is written on the order: the order is seen again, with what is chosen on it.
  void _close() {
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final ConfigModel? configModel =
        Provider.of<SplashController>(context, listen: false).configModel;

    return Consumer2<CheckoutController, OrderDetailsController>(
        builder: (context, checkoutController, orderDetailsController, _) {
      final offline =
          checkoutController.offlinePaymentModel?.offlineMethods ?? const [];

      return LavkooSheet(
        title: getTranslated('choose_payment_method', context),
        action: CustomButton(
            isLoading: orderDetailsController.isLoading,
            buttonText: '${getTranslated('proceed_text', context)}',
            onTap: () async {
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
                    '');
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

                            final answer =
                                await orderDetailsController.duePaymentByWallet(
                                    int.parse(widget.orderId), 'wallet');
                            if (answer.isSuccess) _close();
                          });
                    });
              } else if (orderDetailsController.isWalletChecked &&
                  (Provider.of<ProfileController>(context, listen: false)
                              .balance ??
                          0) <
                      widget.payableAmount) {
                showCustomSnackBarWidget(
                    getTranslated(
                        'wallet_balance_is_insufficient_to_pay', context),
                    context,
                    snackBarType: SnackBarType.error);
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
                showCustomSnackBarWidget(
                    getTranslated('select_payment_method', context), context,
                    snackBarType: SnackBarType.error);
              }

              if ((configModel?.cashOnDelivery ?? false) &&
                  !widget.onlyDigital) {
                checkoutController.updatePaymentSelection();
              }
            }),
        child: _isPaymentMethodsAvailable(context, offline)
            ? PaymentChoices(
                amount: PriceConverter.convertOrderPrice(
                    context, widget.payableAmount,
                    market: orderDetailsController.orders?.market),
                onCash: (configModel?.cashOnDelivery ?? false) &&
                        !widget.onlyDigital
                    ? () => orderDetailsController.setOfflineChecked('cod')
                    : null,
                isCash: orderDetailsController.isCODChecked,
                cashDetails: ChangeAmountField(changeAmountTextController),
                onWallet: configModel?.walletStatus == 1 &&
                        Provider.of<AuthController>(context, listen: false)
                            .isLoggedIn()
                    ? () => orderDetailsController.setOfflineChecked('wallet')
                    : null,
                isWallet: orderDetailsController.isWalletChecked,
                online: [
                  if (configModel?.digitalPayment ?? false)
                    ...?configModel?.offeredPaymentMethods?.indexed,
                ],
                imagePath: configModel?.paymentMethodImagePath,
                chosenOnline: orderDetailsController.paymentMethodIndex,
                onOnline: orderDetailsController.setDigitalPaymentMethodName,
                offline:
                    configModel?.offlinePayment != null ? offline : const [],
                isOffline: orderDetailsController.isOfflineChecked,
                onOffline: () {
                  orderDetailsController.setOfflineChecked('offline');
                  checkoutController.setOfflineChecked('offline');
                },
                chosenOffline:
                    orderDetailsController.offlineMethodSelectedIndex,
                onOfflineMethod: (index) {
                  orderDetailsController.setOfflinePaymentMethodSelectedIndex(
                      index, checkoutController.offlinePaymentModel);
                  checkoutController
                      .setOfflinePaymentMethodSelectedIndex(index);
                },
              )
            : const NoInternetOrDataScreenWidget(
                isNoInternet: false,
                message: 'no_payment_method_available_right_now'),
      );
    });
  }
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
