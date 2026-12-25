import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/marketing/widgets/marketing_consent_boxes_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:provider/provider.dart';

class CreateAccountWidget extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  const CreateAccountWidget({super.key, required this.formKey});

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Consumer<CheckoutController>(builder: (context, checkout, _) {
      Widget password(
              TextEditingController controller,
              String label,
              String? hint,
              TextInputAction action,
              String? Function(String?) validator) =>
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: CustomTextFieldWidget(
                prefixIcon: Images.lockSvg,
                hintText: getTranslated(hint, context),
                labelText: getTranslated(label, context),
                controller: controller,
                isPassword: true,
                required: true,
                inputAction: action,
                validator: validator),
          );

      return LavkooPanel(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          MergeSemantics(
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(getTranslated('create_account_with', context)!,
                          style: textBold.copyWith(
                              fontSize: 14.5,
                              height: 1.4,
                              color: palette.text)),
                      const SizedBox(height: 2),
                      Text(
                          getTranslated(
                              'your_provided_phone_number_use_as_a_login_credential',
                              context)!,
                          style: textRegular.copyWith(
                              fontSize: 13, color: palette.mutedText)),
                    ]),
              ),
              const SizedBox(width: 12),
              Checkbox(
                  value: checkout.isCheckCreateAccount,
                  onChanged: (value) =>
                      checkout.setIsCheckCreateAccount(value!, update: true)),
            ]),
          ),
          if (checkout.isCheckCreateAccount)
            Form(
              key: formKey,
              child: Column(children: [
                password(
                    checkout.passwordController,
                    'password',
                    'minimum_password_length',
                    TextInputAction.next,
                    (value) => ValidateCheck.validatePassword(
                        value, 'password_must_be_required')),
                password(
                    checkout.confirmPasswordController,
                    're_enter_password',
                    're_enter_password',
                    TextInputAction.done,
                    (value) => ValidateCheck.validateConfirmPassword(
                        value, checkout.passwordController.text.trim())),
                MarketingConsentBoxes(
                    block: Provider.of<SplashController>(context, listen: false)
                        .configModel
                        ?.marketingConsent,
                    ticked: checkout.marketingChoice,
                    onChanged: checkout.setMarketingChoice),
              ]),
            ),
        ]),
      );
    });
  }
}
