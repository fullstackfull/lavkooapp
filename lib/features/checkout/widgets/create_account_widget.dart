import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/common/page/lavkoo_tick.dart';
import 'package:syriapharmacy/features/checkout/controllers/checkout_controller.dart';
import 'package:syriapharmacy/features/marketing/widgets/marketing_consent_boxes_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_grows.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Offers a guest an account out of what they have given for the order. A password is all it still asks for.
class CreateAccountWidget extends StatelessWidget {
  final GlobalKey<FormState> formKey;
  const CreateAccountWidget({super.key, required this.formKey});

  @override
  Widget build(BuildContext context) {
    final checkout = context.watch<CheckoutController>();
    final palette = LavkooLook.of(context).palette;
    final isWanted = checkout.isCheckCreateAccount;
    final offer = getTranslated('create_account_with', context)!;
    final motion = LavkooMotion.of(context);

    return LavkooPanel(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 8, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(offer,
                  style: textBold.copyWith(
                      fontSize: 15, height: 1.45, color: palette.text)),
              Text(
                  getTranslated(
                      'your_provided_phone_number_use_as_a_login_credential',
                      context)!,
                  style: textRegular.copyWith(
                      fontSize: 13.5, height: 1.5, color: palette.mutedText)),
            ]),
          ),
          LavkooTick(
              label: offer,
              isChosen: isWanted,
              onTap: () =>
                  checkout.setIsCheckCreateAccount(!isWanted, update: true)),
        ]),
        LavkooGrows(
          duration: motion.distance > 0 ? motion.duration : Duration.zero,
          curve: motion.curve,
          alignment: Alignment.topCenter,
          child: isWanted
              ? _Password(formKey: formKey, checkout: checkout)
              : const SizedBox(width: double.infinity),
        ),
      ]),
    );
  }
}

class _Password extends StatelessWidget {
  const _Password({required this.formKey, required this.checkout});

  final GlobalKey<FormState> formKey;
  final CheckoutController checkout;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(top: 12, end: 8, bottom: 6),
        child: Form(
          key: formKey,
          child: Column(children: [
            CustomTextFieldWidget(
                icon: Icons.lock_outline_rounded,
                labelText: getTranslated('password', context),
                hintText: getTranslated('minimum_password_length', context),
                controller: checkout.passwordController,
                isPassword: true,
                required: true,
                inputAction: TextInputAction.next,
                validator: (value) => ValidateCheck.validatePassword(
                    value, 'password_must_be_required')),
            const SizedBox(height: 14),
            CustomTextFieldWidget(
                icon: Icons.lock_outline_rounded,
                labelText: getTranslated('re_enter_password', context),
                hintText: getTranslated('re_enter_password', context),
                controller: checkout.confirmPasswordController,
                isPassword: true,
                required: true,
                inputAction: TextInputAction.done,
                validator: (value) => ValidateCheck.validateConfirmPassword(
                    value, checkout.passwordController.text.trim())),
            MarketingConsentBoxes(
                block: context
                    .read<SplashController>()
                    .configModel
                    ?.marketingConsent,
                ticked: checkout.marketingChoice,
                onChanged: checkout.setMarketingChoice),
          ]),
        ),
      );
}
