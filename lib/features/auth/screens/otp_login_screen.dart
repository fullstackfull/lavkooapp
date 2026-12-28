import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/enums/from_page.dart';
import 'package:syriapharmacy/features/auth/widgets/condition_check_box_widget.dart';
import 'package:syriapharmacy/features/auth/widgets/social_login_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

class OtpLoginScreen extends StatefulWidget {
  final bool fromLogout;
  final String? fromPage;
  final VoidCallback? onLoginSuccess;
  const OtpLoginScreen(
      {super.key, this.fromLogout = false, this.fromPage, this.onLoginSuccess});

  @override
  State<OtpLoginScreen> createState() => _OtpLoginScreenState();
}

class _OtpLoginScreenState extends State<OtpLoginScreen> {
  String? countryCode;
  final TextEditingController _phoneNumberController = TextEditingController();

  final GlobalKey<FormState> _form = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    countryCode = CountryCode.fromCountryCode(
            Provider.of<SplashController>(context, listen: false)
                .configModel!
                .countryCode!)
        .dialCode;
  }

  @override
  void dispose() {
    _phoneNumberController.dispose();
    super.dispose();
  }

  void _leave() {
    if (widget.fromLogout) {
      RouterHelper.getDashboardRoute(
          action: RouteAction.pushNamedAndRemoveUntil);
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _sendTheCode(AuthController account, ConfigModel config) async {
    // A code is sent only where it can arrive.
    if (!(_form.currentState?.validate() ?? false)) return;

    final phone = countryCode! + _phoneNumberController.text.trim();
    if (config.customerVerification?.firebase == 1) {
      await account.firebaseVerifyPhoneNumber(phone, FromPage.otpLogin,
          toNavigateScreen: widget.fromPage,
          onLoginSuccess: widget.onLoginSuccess);
    } else {
      await account.checkPhoneForOtp(phone, FromPage.otpLogin,
          toNavigateScreen: widget.fromPage,
          onLoginSuccess: widget.onLoginSuccess);
    }
  }

  @override
  Widget build(BuildContext context) {
    final config =
        Provider.of<SplashController>(context, listen: false).configModel!;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.pop(context);
      },
      child: Consumer<AuthController>(
        builder: (context, account, _) => ValueListenableBuilder(
          valueListenable: _phoneNumberController,
          builder: (context, written, form) => Door(
            title:
                '${getTranslated('sign_in_with', context)} ${getTranslated('otp', context)}',
            note: getTranslated('a_code_will_be_sent', context),
            object: LavkooScene.chat,
            opening: written.text.trim().length > 6 ? .5 : 0,
            onBack: _leave,
            child: form!,
          ),
          child: Form(key: _form, child: _asked(account, config)),
        ),
      ),
    );
  }

  Widget _asked(AuthController account, ConfigModel config) {
    final isSending = account.isPhoneNumberVerificationButtonLoading;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      CustomTextFieldWidget(
        showCodePicker: true,
        countryDialCode: countryCode,
        onCountryChanged: (CountryCode value) => countryCode = value.dialCode,
        controller: _phoneNumberController,
        inputType: TextInputType.phone,
        inputAction: TextInputAction.done,
        labelText: getTranslated('mobile_number', context),
        validator: (written) => ValidateCheck.validatePhoneNoText(
            written?.trim(), countryCode, 'enter_phone_number'),
      ),
      const SizedBox(height: 8),
      const ConditionCheckBoxTwoLine(),
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: DoorTick(
          isOn: account.isActiveRememberMe,
          onTap: account.toggleRememberMe,
          label: getTranslated('remember', context)!,
        ),
      ),
      const SizedBox(height: 12),
      CustomButton(
        isLoading: isSending,
        buttonText: getTranslated('get_otp', context),
        onTap: account.isAcceptTerms && !isSending
            ? () => _sendTheCode(account, config)
            : null,
      ),
      if (_isShowSocialLoginButton(
          config, config.customerLogin?.socialMediaLoginOptions)) ...[
        DoorOr(getTranslated('or', context)!),
        SocialLoginWidget(
            fromPage: widget.fromPage, onLoginSuccess: widget.onLoginSuccess),
      ],
      const SizedBox(height: 14),
      DoorAsGuest(onTap: () {
        if (account.isLoading) return;
        account.removeGoogleLogIn();
        account.getGuestIdUrl();
        RouterHelper.getDashboardRoute(
            action: RouteAction.pushNamedAndRemoveUntil);
      }),
    ]);
  }
}

bool _isShowSocialLoginButton(
    ConfigModel configModel, SocialMediaLoginOptions? socialStatus) {
  return (configModel.customerLogin?.loginOption?.socialMediaLogin == 1) &&
      (configModel.customerLogin?.loginOption?.manualLogin != 1) &&
      ((socialStatus?.apple == 1 &&
              defaultTargetPlatform == TargetPlatform.iOS) ||
          socialStatus?.google == 1 ||
          socialStatus?.facebook == 1);
}
