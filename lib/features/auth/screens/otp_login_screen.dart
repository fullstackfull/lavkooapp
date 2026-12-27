import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/enums/from_page.dart';
import 'package:syriapharmacy/features/auth/widgets/condition_check_box_widget.dart';
import 'package:syriapharmacy/features/auth/widgets/social_login_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:provider/provider.dart';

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
  TextEditingController? _phoneNumberController;

  @override
  void initState() {
    super.initState();
    _phoneNumberController = TextEditingController();

    final ConfigModel configModel =
        Provider.of<SplashController>(context, listen: false).configModel!;
    countryCode ??=
        CountryCode.fromCountryCode(configModel.countryCode!).dialCode;
  }

  void _leave() {
    if (widget.fromLogout) {
      RouterHelper.getDashboardRoute(
          action: RouteAction.pushNamedAndRemoveUntil);
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ConfigModel configModel =
        Provider.of<SplashController>(context, listen: false).configModel!;
    final SocialMediaLoginOptions? socialStatus =
        configModel.customerLogin?.socialMediaLoginOptions;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        Navigator.pop(context);
      },
      child: Door(
        title:
            '${getTranslated('sign_in_with', context)} ${getTranslated('otp', context)}',
        note: getTranslated('a_code_will_be_sent', context),
        onBack: _leave,
        child: Consumer<AuthController>(builder: (context, authProvider, _) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CustomTextFieldWidget(
                    showCodePicker: true,
                    countryDialCode: countryCode,
                    onCountryChanged: (CountryCode value) {
                      countryCode = value.dialCode;
                    },
                    isShowBorder: true,
                    controller: _phoneNumberController,
                    inputType: TextInputType.phone,
                    labelText: getTranslated('mobile_number', context)),
                const SizedBox(height: 8),
                const ConditionCheckBoxTwoLine(),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: DoorTick(
                    isOn: authProvider.isActiveRememberMe,
                    onTap: () => authProvider.toggleRememberMe(),
                    label: getTranslated('remember', context)!,
                  ),
                ),
                const SizedBox(height: 14),
                CustomButton(
                    isLoading:
                        authProvider.isPhoneNumberVerificationButtonLoading,
                    buttonText: getTranslated('get_otp', context),
                    onTap: authProvider.isAcceptTerms &&
                            !authProvider.isPhoneNumberVerificationButtonLoading
                        ? () async {
                            if (_phoneNumberController!.text.isEmpty) {
                              showCustomSnackBarWidget(
                                  getTranslated('enter_phone_number', context),
                                  context,
                                  snackBarType: SnackBarType.warning);
                            } else if (ValidateCheck.validatePhoneNoText(
                                    _phoneNumberController!.text.trim(),
                                    countryCode,
                                    'enter_phone_number')
                                case final String fault) {
                              // A code is sent only where it can arrive.
                              showCustomSnackBarWidget(fault, context,
                                  snackBarType: SnackBarType.warning);
                            } else {
                              String phoneWithCountryCode = countryCode! +
                                  _phoneNumberController!.text.trim();

                              if (configModel.customerVerification?.firebase ==
                                  1) {
                                await authProvider.firebaseVerifyPhoneNumber(
                                    phoneWithCountryCode, FromPage.otpLogin,
                                    toNavigateScreen: widget.fromPage,
                                    onLoginSuccess: widget.onLoginSuccess);
                              } else {
                                await authProvider.checkPhoneForOtp(
                                    phoneWithCountryCode, FromPage.otpLogin,
                                    toNavigateScreen: widget.fromPage,
                                    onLoginSuccess: widget.onLoginSuccess);
                              }
                            }
                          }
                        : null),
                if (_isShowSocialLoginButton(configModel, socialStatus)) ...[
                  DoorOr(getTranslated('or', context)!),
                  SocialLoginWidget(
                      fromPage: widget.fromPage,
                      onLoginSuccess: widget.onLoginSuccess),
                ],
                const SizedBox(height: 14),
                DoorAsGuest(onTap: () {
                  if (!authProvider.isLoading) {
                    authProvider.removeGoogleLogIn();
                    authProvider.getGuestIdUrl();
                    RouterHelper.getDashboardRoute(
                        action: RouteAction.pushNamedAndRemoveUntil);
                  }
                }),
              ]);
        }),
      ),
    );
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
