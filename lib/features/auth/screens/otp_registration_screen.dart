import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/models/signup_model.dart';
import 'package:syriapharmacy/features/auth/domain/models/user_log_data.dart';
import 'package:syriapharmacy/features/auth/enums/from_page.dart';
import 'package:syriapharmacy/features/marketing/widgets/marketing_consent_boxes_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/number_checker_helper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';

class OtpRegistrationScreen extends StatefulWidget {
  final String tempToken;
  final String userInput;
  final String? userName;
  final String? toNavigateScreen;
  final VoidCallback? onLoginSuccess;
  const OtpRegistrationScreen(
      {super.key,
      required this.tempToken,
      required this.userInput,
      this.userName,
      this.toNavigateScreen,
      this.onLoginSuccess});

  @override
  State<OtpRegistrationScreen> createState() => _OtpRegistrationScreenState();
}

class _OtpRegistrationScreenState extends State<OtpRegistrationScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneNumberController = TextEditingController();
  late final TextEditingController _nameController =
      TextEditingController(text: widget.userName);
  final GlobalKey<FormState> _form = GlobalKey<FormState>();

  /// Whether the customer came by a telephone number; otherwise by the address of an account elsewhere.
  late final bool _cameByNumber = NumberCheckerHelper.isNumber(
      widget.userInput.trim().replaceAll('+', ''));

  late final ConfigModel _config =
      Provider.of<SplashController>(context, listen: false).configModel!;
  late String? countryCode =
      CountryCode.fromCountryCode(_config.countryCode!).dialCode;

  /// The marketing channels the customer has ticked on this form. Empty until they tick one, as on the sign-up form.
  Set<String> _marketingChoice = <String>{};

  Map<String, String> get _marketingConsent =>
      _config.marketingConsent?.answer(_marketingChoice) ??
      const <String, String>{};

  @override
  void dispose() {
    _emailController.dispose();
    _nameController.dispose();
    _phoneNumberController.dispose();
    super.dispose();
  }

  void _register(AuthController account) {
    if (!(_form.currentState?.validate() ?? false)) return;
    _cameByNumber ? _registerByNumber(account) : _registerByMail(account);
  }

  Future<void> _registerByNumber(AuthController account) async {
    final email = _emailController.text.trim();
    final answer = await account.registerWithOtp(_nameController.text.trim(),
        email: email,
        phone: widget.userInput,
        marketingConsent: _marketingConsent);
    if (!answer.isSuccess) return;

    if (account.isActiveRememberMe) {
      final country = NumberCheckerHelper.getCountryCode(widget.userInput)!;
      account.saveUserEmailAndPassword(UserLogData(
        countryCode: country,
        phoneNumber: widget.userInput.substring(country.length),
        email: email,
        password: null,
      ));
    } else {
      account.clearUserEmailAndPassword();
    }
    if (mounted) _comeIn(account);
  }

  Future<void> _registerByMail(AuthController account) async {
    final phone = countryCode! + _phoneNumberController.text.trim();
    final (answer, tempToken) = await account.registerWithSocialMedia(
        _nameController.text.trim(),
        email: widget.userInput,
        phone: phone,
        marketingConsent: _marketingConsent);

    if (!answer.isSuccess) {
      if (!mounted) return;
      showCustomSnackBarWidget(answer.message, context,
          snackBarType: SnackBarType.error);
    } else if (tempToken != null) {
      account.sendVerificationCode(_config, SignUpModel(phone: phone),
          type: 'phone', fromPage: FromPage.login);
    } else {
      account.saveUserEmailAndPassword(UserLogData(
        countryCode: countryCode,
        phoneNumber: phone,
        email: widget.userInput,
        password: null,
      ));
      if (mounted) _comeIn(account);
    }
  }

  void _comeIn(AuthController account) =>
      account.navigateToHome(widget.toNavigateScreen, widget.onLoginSuccess);

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge(
            [_nameController, _emailController, _phoneNumberController]),
        builder: (context, form) {
          final name = _nameController.text.trim();
          final other =
              _cameByNumber ? _emailController : _phoneNumberController;

          return Door(
            title: name.isEmpty
                ? getTranslated('sign_up', context)!
                : '${getTranslated('hello', context)} $name',
            note: getTranslated(
                'just_one_step_away_will_help_make_your_profile', context),
            // The code before this page has opened the gate half already.
            opening: .5 +
                (name.isEmpty ? 0 : .25) +
                (other.text.trim().isEmpty ? 0 : .25),
            onBack: Navigator.canPop(context)
                ? () => Navigator.maybePop(context)
                : null,
            child: form!,
          );
        },
        child: Form(key: _form, child: _asked(context)),
      );

  Widget _asked(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CustomTextFieldWidget(
            controller: _nameController,
            inputType: TextInputType.name,
            labelText: getTranslated('name', context),
            validator: (written) => ValidateCheck.validateEmptyText(
                written, 'please_enter_your_name'),
            required: true),
        const SizedBox(height: 12),
        if (_cameByNumber)
          CustomTextFieldWidget(
              controller: _emailController,
              inputType: TextInputType.emailAddress,
              labelText: getTranslated('email', context))
        else
          CustomTextFieldWidget(
              showCodePicker: true,
              countryDialCode: countryCode,
              onCountryChanged: (CountryCode value) =>
                  countryCode = value.dialCode,
              controller: _phoneNumberController,
              inputType: TextInputType.phone,
              labelText: getTranslated('mobile_number', context),
              validator: (written) => ValidateCheck.validateEmptyText(
                  written, 'enter_phone_number'),
              required: true),
        // What the shop asks about marketing, and nothing when it asks nothing: an account made here is asked what the
        // sign-up form asks.
        MarketingConsentBoxes(
            block: _config.marketingConsent,
            ticked: _marketingChoice,
            onChanged: (Set<String> ticked) =>
                setState(() => _marketingChoice = ticked)),
        const SizedBox(height: 18),
        Consumer<AuthController>(
          builder: (context, account, _) => CustomButton(
              isLoading: account.isPhoneNumberVerificationButtonLoading,
              buttonText: getTranslated('done', context),
              onTap: () => _register(account)),
        ),
      ]);
}
