import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/basewidget/no_internet_screen_widget.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/checkout/widgets/ways_to_pay.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:provider/provider.dart';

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
    // Where the shop marks a way itself, nothing is marked here over what stands chosen.
    if (checkoutController.waysOfTheBasket?.methods == null &&
        (configModel?.cashOnDelivery ?? false) &&
        !widget.onlyDigital &&
        !checkoutController.isCODChecked) {
      checkoutController.setOfflineChecked('cod', notify: false);
    }
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final ConfigModel? configModel =
        Provider.of<SplashController>(context, listen: false).configModel;
    final bool takesCash =
        WaysToPay.takesCash(configModel, onlyDigital: widget.onlyDigital);

    return Consumer<CheckoutController>(
        builder: (context, checkoutController, _) {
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
          child: WaysToPay(
            onlyDigital: widget.onlyDigital,
            payableAmount: widget.payableAmount,
            change: changeAmountTextController,
            whenNone: const NoInternetOrDataScreenWidget(
                message: 'no_payment_method_available_right_now'),
          ),
        ),
      );
    });
  }
}
