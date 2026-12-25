import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/checkout/widgets/payment_choices.dart';
import 'package:flutter/services.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/wallet/controllers/wallet_controller.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:provider/provider.dart';

class AddFundDialogueWidget extends StatelessWidget {
  const AddFundDialogueWidget(
      {super.key,
      required this.focusNode,
      required this.inputAmountController});
  final FocusNode focusNode;
  final TextEditingController inputAmountController;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;

    return Consumer2<CheckoutController, SplashController>(
        builder: (context, digitalPaymentProvider, configProvider, _) {
      final config = configProvider.configModel;

      return Dialog(
        backgroundColor: palette.surface,
        insetPadding: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: look.cardCorners),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(getTranslated('add_fund_to_wallet', context)!,
                        style: tajawalBlack.copyWith(
                            fontSize: 20, color: palette.text)),
                  ),
                  IconButton(
                      tooltip:
                          MaterialLocalizations.of(context).closeButtonTooltip,
                      onPressed: () => Navigator.pop(context),
                      icon:
                          Icon(Icons.close_rounded, color: palette.mutedText)),
                ]),
                Text(
                    getTranslated(
                        'add_fund_form_secured_digital_payment_gateways',
                        context)!,
                    style: textRegular.copyWith(
                        fontSize: 13.5, height: 1.6, color: palette.mutedText)),
                const SizedBox(height: 16),
                TextField(
                  controller: inputAmountController,
                  focusNode: focusNode,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))
                  ],
                  textAlign: TextAlign.center,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: tajawalBlack.copyWith(
                      fontSize: 28, color: palette.primary),
                  decoration: InputDecoration(
                    hintText: getTranslated('amount_hint_example', context) ??
                        'Ex 150',
                    hintStyle: textRegular.copyWith(
                        fontSize: 20, color: palette.mutedText),
                    prefixIcon: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                          PriceConverter.currencySymbolToShow(context) ?? '',
                          style: textBold.copyWith(
                              fontSize: 15, color: palette.mutedText)),
                    ),
                    prefixIconConstraints: const BoxConstraints(),
                    border: OutlineInputBorder(
                        borderRadius: look.innerCorners,
                        borderSide: BorderSide.none),
                    filled: true,
                    fillColor: palette.surfaceAlt,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 18),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                    getTranslated('min_max_add_fund_amount', context)!
                        .replaceAll(
                            '{min}',
                            PriceConverter.convertPrice(
                                context, config?.minimumAddFundAmount))
                        .replaceAll(
                            '{max}',
                            PriceConverter.convertPrice(
                                context,
                                config?.maximumAddFundAmount ??
                                    double.infinity)),
                    textAlign: TextAlign.center,
                    style: textRegular.copyWith(
                        fontSize: 12.5, color: palette.mutedText)),
                const SizedBox(height: 18),
                Text(getTranslated('add_money_via_online', context)!,
                    style: tajawalHeavy.copyWith(
                        fontSize: 15, color: palette.text)),
                Text(getTranslated('fast_and_secure', context)!,
                    style: textRegular.copyWith(
                        fontSize: 12.5, color: palette.mutedText)),
                const SizedBox(height: 10),
                PaymentChoices(
                    online: [...?config?.offeredPaymentMethods?.indexed],
                    imagePath: config?.paymentMethodImagePath,
                    chosenOnline: digitalPaymentProvider.paymentMethodIndex,
                    onOnline:
                        digitalPaymentProvider.setDigitalPaymentMethodName),
                const SizedBox(height: 8),
                CustomButton(
                    buttonText: getTranslated('add_fund', context)!,
                    onTap: () {
                      if (digitalPaymentProvider
                          .selectedDigitalPaymentMethodName.isEmpty) {
                        digitalPaymentProvider.setDigitalPaymentMethodName(
                            0,
                            configProvider.configModel!
                                .offeredPaymentMethods![0].keyName!);
                      }
                      if (inputAmountController.text.trim().isEmpty) {
                        showCustomSnackBarWidget(
                            getTranslated('please_input_amount', context),
                            context,
                            snackBarType: SnackBarType.warning);
                      } else if (double.parse(
                              inputAmountController.text.trim()) <=
                          0) {
                        showCustomSnackBarWidget(
                            getTranslated('please_input_amount', context),
                            context,
                            snackBarType: SnackBarType.warning);
                      } else if (digitalPaymentProvider.paymentMethodIndex ==
                          -1) {
                        showCustomSnackBarWidget(
                            getTranslated(
                                'please_select_any_payment_type', context),
                            context,
                            snackBarType: SnackBarType.warning);
                      } else {
                        Provider.of<WalletController>(context, listen: false)
                            .addFundToWallet(
                          inputAmountController.text.trim(),
                          digitalPaymentProvider
                              .selectedDigitalPaymentMethodName,
                        )
                            .then((response) {
                          inputAmountController.clear();
                          Navigator.pop(Get.context!);
                        });
                      }
                    }),
              ]),
        ),
      );
    });
  }
}
