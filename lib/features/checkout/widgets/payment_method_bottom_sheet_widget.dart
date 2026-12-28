import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/checkout/widgets/payment_choices.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/offline_payment/domain/models/offline_payment_model.dart';
import 'package:syriapharmacy/features/order_details/widgets/order_payment_bottomsheet_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';

class PaymentMethodBottomSheetWidget extends StatefulWidget {
  final bool onlyDigital;

  /// What the order comes to, in the money the app's prices are in: a way of paying later is for orders of certain amounts alone.
  final double payableAmount;
  const PaymentMethodBottomSheetWidget({
    super.key,
    required this.onlyDigital,
    required this.payableAmount,
  });
  @override
  PaymentMethodBottomSheetWidgetState createState() =>
      PaymentMethodBottomSheetWidgetState();
}

class PaymentMethodBottomSheetWidgetState
    extends State<PaymentMethodBottomSheetWidget> {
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

  String? _balance(BuildContext context) {
    final balance = Provider.of<ProfileController>(context).balance;
    return balance == null
        ? null
        : '${getTranslated('your_current_balance', context)}: '
            '${inOnePiece(PriceConverter.convertPrice(context, balance))}';
  }

  /// The places in [ConfigModel.checkoutPaymentMethods] of what this order may be paid with: every gateway, and of the ways of paying later the
  /// ones that take an order of this amount. Places, because the choice is kept as one.
  List<int> _offeredForThisOrder(ConfigModel? configModel) {
    final List<PaymentMethods> methods =
        configModel?.checkoutPaymentMethods ?? const <PaymentMethods>[];

    return <int>[
      for (final (int place, PaymentMethods method) in methods.indexed)
        if (method is! PayLaterMethod ||
            method.takes(PriceConverter.amountIn(context, widget.payableAmount,
                currencyCode: method.currency)))
          place,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final ConfigModel? configModel =
        Provider.of<SplashController>(context, listen: false).configModel;
    final bool takesCash =
        (configModel?.cashOnDelivery ?? false) && !widget.onlyDigital;

    return Consumer<CheckoutController>(
        builder: (context, checkoutController, _) {
      final offline =
          checkoutController.offlinePaymentModel?.offlineMethods ?? const [];
      final offered = _offeredForThisOrder(configModel);

      return PopScope(
        onPopInvokedWithResult: (_, __) {
          if (checkoutController.isCODChecked) {
            checkoutController.onChangeCashChangesAmount(
                double.tryParse(changeAmountTextController.text));
          } else {
            checkoutController.onChangeCashChangesAmount(null);
          }
        },
        child: LavkooSheet(
          title: getTranslated('choose_payment_method', context),
          action: CustomButton(
              buttonText: getTranslated('save', context),
              onTap: () {
                Navigator.of(context).pop();
                if (takesCash) {
                  checkoutController.updatePaymentSelection();
                }
              }),
          child: _isPaymentMethodsAvailable(context, offline,
                  isOnlinePaymentMethodsOn: offered.isNotEmpty)
              ? PaymentChoices(
                  amount: PriceConverter.convertPrice(
                      context, widget.payableAmount),
                  balance: _balance(context),
                  onCash: takesCash
                      ? () => checkoutController.setOfflineChecked('cod')
                      : null,
                  isCash: checkoutController.isCODChecked,
                  cashDetails: ChangeAmountField(changeAmountTextController),
                  onWallet: configModel?.walletStatus == 1 &&
                          Provider.of<AuthController>(context, listen: false)
                              .isLoggedIn()
                      ? () => checkoutController.setOfflineChecked('wallet')
                      : null,
                  isWallet: checkoutController.isWalletChecked,
                  online: [
                    if (configModel?.digitalPayment ?? false)
                      for (final place in offered)
                        (place, configModel!.checkoutPaymentMethods[place]),
                  ],
                  imagePath: configModel?.paymentMethodImagePath,
                  chosenOnline: checkoutController.paymentMethodIndex,
                  onOnline: checkoutController.setDigitalPaymentMethodName,
                  offline:
                      configModel?.offlinePayment != null ? offline : const [],
                  isOffline: checkoutController.isOfflineChecked,
                  onOffline: () =>
                      checkoutController.setOfflineChecked('offline'),
                  chosenOffline: checkoutController.offlineMethodSelectedIndex,
                  onOfflineMethod:
                      checkoutController.setOfflinePaymentMethodSelectedIndex,
                )
              : const NoInternetOrDataScreenWidget(
                  isNoInternet: false,
                  message: 'no_payment_method_available_right_now'),
        ),
      );
    });
  }
}

bool _isPaymentMethodsAvailable(
    BuildContext context, List<OfflineMethods>? offlineMethods,
    {required bool isOnlinePaymentMethodsOn}) {
  final ConfigModel? configModel =
      Provider.of<SplashController>(context, listen: false).configModel;

  bool isCashOnDeliveryOn = configModel?.cashOnDelivery ?? false;
  bool isWalletOn = configModel?.walletStatus == 1 &&
      Provider.of<AuthController>(context, listen: false).isLoggedIn();
  bool isOfflinePaymentMethodsOn = offlineMethods?.isNotEmpty ?? false;

  return isCashOnDeliveryOn ||
      isWalletOn ||
      isOnlinePaymentMethodsOn ||
      isOfflinePaymentMethodsOn;
}
