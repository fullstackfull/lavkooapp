import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_field_group.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
import 'package:syriapharmacy/features/auth/domain/models/register_model.dart';
import 'package:syriapharmacy/features/auth/widgets/condition_check_box_widget.dart';
import 'package:syriapharmacy/features/marketing/widgets/marketing_consent_boxes_widget.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:provider/provider.dart';

/// The first name as it stands in the form, and the share of what is asked for that is written.
typedef SignUpWritten = ({String name, double share});

class SignUpWidget extends StatefulWidget {
  final bool fromLogout;
  final String? fromPage;
  final VoidCallback? onLoginSuccess;
  final String? referCode;

  /// Told how far the form is, for the page round it.
  final ValueNotifier<SignUpWritten>? howFar;
  const SignUpWidget(
      {super.key,
      required this.fromLogout,
      this.fromPage,
      this.onLoginSuccess,
      this.referCode,
      this.howFar});

  @override
  SignUpWidgetState createState() => SignUpWidgetState();
}

class SignUpWidgetState extends State<SignUpWidget> {
  final TextEditingController _firstNameController = TextEditingController();
  final TextEditingController _lastNameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  final TextEditingController _referController = TextEditingController();

  final FocusNode _fNameFocus = FocusNode();
  final FocusNode _lNameFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final FocusNode _confirmPasswordFocus = FocusNode();
  final FocusNode _referFocus = FocusNode();

  RegisterModel register = RegisterModel();
  final GlobalKey<FormState> signUpFormKey = GlobalKey<FormState>();

  /// The marketing channels the customer has ticked on this form (A2-13). EMPTY until they tick one: a box this app ticked for them
  /// would record a decision they did not make. The shop may ask nothing at all, in which case no box is drawn and this stays empty.
  Set<String> _marketingChoice = <String>{};

  Future<void> route(bool isRoute, String? token, String? tempToken,
      String? errorMessage) async {
    if (!isRoute) {
      showCustomSnackBarWidget(errorMessage, context,
          snackBarType: SnackBarType.error);
      return;
    }
    final config =
        Provider.of<SplashController>(context, listen: false).configModel!;
    final account = Provider.of<AuthController>(context, listen: false);

    if (config.emailVerification!) {
      final mail = _emailController.text;
      final answer = await account.sendOtpToEmail(mail, tempToken!);
      if (answer.response?.statusCode == 200) account.updateEmail(mail);
    } else if (config.phoneVerification!) {
      final phone = account.countryDialCode + _phoneController.text.trim();
      final answer = await account.sendOtpToPhone(phone, tempToken!);
      if (answer.isSuccess) account.updatePhone(phone);
    } else {
      await Provider.of<ProfileController>(context, listen: false)
          .getUserInfo(context);
      if (!mounted) return;
      for (final field in [..._asked, _referController]) {
        field.clear();
      }
    }
  }

  @override
  void initState() {
    super.initState();
    Provider.of<AuthController>(context, listen: false).setCountryCode(
        CountryCode.fromCountryCode(
                Provider.of<SplashController>(context, listen: false)
                    .configModel!
                    .countryCode!)
            .dialCode!,
        notify: false);
    _referController.text = widget.referCode ?? '';
    for (final field in _asked) {
      field.addListener(_tellHowFar);
    }
  }

  List<TextEditingController> get _asked => [
        _firstNameController,
        _lastNameController,
        _emailController,
        _phoneController,
        _passwordController,
        _confirmPasswordController,
      ];

  void _tellHowFar() => widget.howFar?.value = (
        name: _firstNameController.text.trim(),
        share: _asked.where((field) => field.text.trim().isNotEmpty).length /
            _asked.length,
      );

  @override
  void dispose() {
    for (final field in [..._asked, _referController]) {
      field.dispose();
    }
    super.dispose();
  }

  void _signUp(AuthController account, ConfigModel config) {
    if (!(signUpFormKey.currentState?.validate() ?? false)) return;

    register.fName = _firstNameController.text.trim();
    register.lName = _lastNameController.text.trim();
    register.email = _emailController.text.trim();
    register.phone = account.countryDialCode + _phoneController.text.trim();
    register.password = _passwordController.text.trim();
    register.referCode = _referController.text.trim();
    // The fields the SERVER named, which is the whole reason the config block carries them: a name this app
    // invented would be a box the customer answered and nobody read.
    register.marketingConsent =
        config.marketingConsent?.answer(_marketingChoice) ??
            const <String, String>{};
    account.registration(
        register, route, config, widget.fromPage, widget.onLoginSuccess);
  }

  @override
  Widget build(BuildContext context) {
    final config = Provider.of<SplashController>(context).configModel;
    final account = Provider.of<AuthController>(context);

    return Form(
      key: signUpFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LavkooFieldGroup(getTranslated('who_you_are', context)!, children: [
            CustomTextFieldWidget(
              labelText: getTranslated('first_name', context),
              inputType: TextInputType.name,
              required: true,
              focusNode: _fNameFocus,
              nextFocus: _lNameFocus,
              capitalization: TextCapitalization.words,
              controller: _firstNameController,
              validator: (value) => ValidateCheck.validateEmptyText(
                  value, "first_name_field_is_required"),
            ),
            CustomTextFieldWidget(
              labelText: getTranslated('last_name', context),
              focusNode: _lNameFocus,
              nextFocus: _emailFocus,
              required: true,
              capitalization: TextCapitalization.words,
              controller: _lastNameController,
              validator: (value) => ValidateCheck.validateEmptyText(
                  value, "last_name_field_is_required"),
            ),
          ]),
          LavkooFieldGroup(getTranslated('how_we_reach_you', context)!, children: [
            CustomTextFieldWidget(
              hintText: getTranslated('enter_your_email', context),
              labelText: getTranslated('email', context),
              focusNode: _emailFocus,
              nextFocus: _phoneFocus,
              required: true,
              inputType: TextInputType.emailAddress,
              controller: _emailController,
              validator: ValidateCheck.validateEmail,
            ),
            CustomTextFieldWidget(
              hintText: getTranslated('enter_mobile_number', context),
              labelText: getTranslated('mobile_number', context),
              controller: _phoneController,
              focusNode: _phoneFocus,
              nextFocus: _passwordFocus,
              required: true,
              showCodePicker: true,
              countryDialCode: account.countryDialCode,
              onCountryChanged: (CountryCode countryCode) {
                _phoneFocus.requestFocus();
                account.setCountryCode(countryCode.dialCode!);
              },
              validator: (value) => ValidateCheck.validatePhoneNoText(
                  value, account.countryDialCode, "phone_must_be_required"),
              inputType: TextInputType.phone,
            ),
          ]),
          LavkooFieldGroup(getTranslated('your_key', context)!, children: [
            CustomTextFieldWidget(
              hintText: getTranslated('minimum_password_length', context),
              labelText: getTranslated('password', context),
              controller: _passwordController,
              focusNode: _passwordFocus,
              isPassword: true,
              required: true,
              nextFocus: _confirmPasswordFocus,
              validator: (value) => ValidateCheck.validatePassword(
                  value, "password_must_be_required"),
            ),
            CustomTextFieldWidget(
              isPassword: true,
              required: true,
              labelText: getTranslated('re_enter_password', context),
              controller: _confirmPasswordController,
              focusNode: _confirmPasswordFocus,
              inputAction: TextInputAction.done,
              validator: (value) => ValidateCheck.validateConfirmPassword(
                  value, _passwordController.text.trim()),
            ),
          ]),
          if (config?.refEarningStatus == "1")
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: CustomTextFieldWidget(
                hintText: getTranslated('enter_refer_code', context),
                labelText: getTranslated('referral_code', context),
                controller: _referController,
                focusNode: _referFocus,
                icon: Icons.card_giftcard_rounded,
                inputAction: TextInputAction.done,
              ),
            ),
          const ConditionCheckBox(),

          // What the shop asks about marketing, and NOTHING when it asks nothing -- which is every shop today, so this form is
          // unchanged until an operator switches the question on (A2-13).
          MarketingConsentBoxes(
            block: config?.marketingConsent,
            ticked: _marketingChoice,
            onChanged: (Set<String> ticked) =>
                setState(() => _marketingChoice = ticked),
          ),
          const SizedBox(height: 16),
          CustomButton(
            isLoading: account.isLoading,
            onTap:
                account.isAcceptTerms ? () => _signUp(account, config!) : null,
            buttonText: getTranslated('sign_up', context),
          ),
          if (!account.isLoading) ...[
            const SizedBox(height: 14),
            DoorWay(
              before: getTranslated('already_have_account', context)!,
              go: getTranslated('sign_in', context)!,
              onTap: () {
                account.getGuestIdUrl();
                Navigator.pop(context);
              },
            ),
          ],
        ],
      ),
    );
  }
}
