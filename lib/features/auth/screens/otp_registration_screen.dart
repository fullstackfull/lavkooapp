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
  TextEditingController? _emailController;
  TextEditingController? _nameController;
  TextEditingController? _phoneNumberController;
  String? countryCode;

  /// The marketing channels the customer has ticked on this form. Empty until they tick one, as on the sign-up form.
  Set<String> _marketingChoice = <String>{};

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController();
    _nameController = TextEditingController();
    _phoneNumberController = TextEditingController();

    final configModel =
        Provider.of<SplashController>(context, listen: false).configModel!;
    countryCode ??=
        CountryCode.fromCountryCode(configModel.countryCode!).dialCode;

    if (widget.userName != null && widget.userName!.isNotEmpty) {
      _nameController?.text = widget.userName!;
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isNumber = NumberCheckerHelper.isNumber(
        widget.userInput.trim().replaceAll('+', ''));
    final configModel =
        Provider.of<SplashController>(context, listen: false).configModel!;

    return Door(
      title: getTranslated('sign_up', context)!,
      note: getTranslated(
          'just_one_step_away_will_help_make_your_profile', context)!,
      onBack:
          Navigator.canPop(context) ? () => Navigator.maybePop(context) : null,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        CustomTextFieldWidget(
            isShowBorder: true,
            controller: _nameController,
            inputType: TextInputType.emailAddress,
            showLabelText: true,
            labelText: getTranslated('name', context)!,
            required: true),
        const SizedBox(height: 16),
        isNumber
            ? CustomTextFieldWidget(
                isShowBorder: true,
                hintText: '',
                controller: _emailController,
                inputType: TextInputType.emailAddress,
                labelText: getTranslated('email', context)!)
            : CustomTextFieldWidget(
                showCodePicker: true,
                countryDialCode: countryCode,
                onCountryChanged: (CountryCode value) {
                  countryCode = value.dialCode;
                },
                isShowBorder: true,
                hintText: '',
                controller: _phoneNumberController,
                inputType: TextInputType.phone,
                labelText: getTranslated('mobile_number', context)!),
        const SizedBox(height: 16),
        // What the shop asks about marketing, and nothing when it asks nothing: an account made here is asked what the
                                // sign-up form asks.
                                MarketingConsentBoxes(
            block: configModel.marketingConsent,
            ticked: _marketingChoice,
            onChanged: (Set<String> ticked) =>
                setState(() => _marketingChoice = ticked)),
        const SizedBox(height: 8),
        Consumer<AuthController>(builder: (context, authProvider, child) {
          return CustomButton(
            isLoading: authProvider.isPhoneNumberVerificationButtonLoading,
            buttonText: getTranslated('done', context)!,
            onTap: () {
                                      String name =
                                          _nameController!.text.trim();
                                      String email =
                                          _emailController!.text.trim();
                                      String phone =
                                          _phoneNumberController!.text.trim();

                                      final Map<String, String>
                                          marketingConsent = configModel
                                                  .marketingConsent
                                                  ?.answer(_marketingChoice) ??
                                              const <String, String>{};

                                      if (_nameController!.text.isEmpty) {
                                        showCustomSnackBarWidget(
                                            getTranslated(
                                                'please_enter_your_name',
                                                context),
                                            context,
                                            snackBarType: SnackBarType.warning);
                                      } else if (!isNumber && phone.isEmpty) {
                                        showCustomSnackBarWidget(
                                            getTranslated(
                                                'enter_phone_number', context),
                                            context,
                                            snackBarType: SnackBarType.warning);
                                      } else {
                                        if (isNumber) {
                                          authProvider
                                              .registerWithOtp(name,
                                                  email: email,
                                                  phone: widget.userInput,
                                                  marketingConsent:
                                                      marketingConsent)
                                              .then((value) {
                                            if (value.isSuccess) {
                                              if (authProvider
                                                  .isActiveRememberMe) {
                                                String userCountryCode =
                                                    NumberCheckerHelper
                                                        .getCountryCode(
                                                            widget.userInput)!;
                                                authProvider
                                                    .saveUserEmailAndPassword(
                                                        UserLogData(
                                                  countryCode: userCountryCode,
                                                  phoneNumber: widget.userInput
                                                      .substring(userCountryCode
                                                          .length),
                                                  email: email,
                                                  password: null,
                                                ));
                                              } else {
                                                authProvider
                                                    .clearUserEmailAndPassword();
                                              }
                                              if (context.mounted) {
                                                authProvider.navigateToHome(
                                                    widget.toNavigateScreen,
                                                    widget.onLoginSuccess);
                                              }
                                            }
                                          });
                                        } else {
                                          phone = countryCode! + phone;

                                          authProvider
                                              .registerWithSocialMedia(name,
                                                  email: widget.userInput,
                                                  phone: phone,
                                                  marketingConsent:
                                                      marketingConsent)
                                              .then((value) {
                                            final (responseModel, tempToken) =
                                                value;
                                            if (responseModel.isSuccess &&
                                                tempToken == null) {
                                              authProvider
                                                  .saveUserEmailAndPassword(
                                                      UserLogData(
                                                countryCode: countryCode,
                                                phoneNumber: phone,
                                                email: widget.userInput,
                                                password: null,
                                              ));

                                              if (context.mounted) {
                                                authProvider.navigateToHome(
                                                    widget.toNavigateScreen,
                                                    widget.onLoginSuccess);
                                              }
                                            } else if (responseModel
                                                    .isSuccess &&
                                                tempToken != null) {
                                              authProvider.sendVerificationCode(
                                                configModel,
                                                SignUpModel(phone: phone),
                                                type: 'phone',
                                                fromPage: FromPage.login,
                                              );
                                            } else {
                                              showCustomSnackBarWidget(
                                                  responseModel.message,
                                                  context,
                                                  snackBarType: SnackBarType.error);
                                            }
                                          });
                                        }
                                      }
                                    },
          );
        }),
      ]),
    );
  }
}
