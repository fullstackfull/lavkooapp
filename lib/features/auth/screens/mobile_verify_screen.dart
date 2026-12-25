import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:provider/provider.dart';

class MobileVerificationScreen extends StatefulWidget {
  final String tempToken;
  const MobileVerificationScreen(this.tempToken, {super.key});

  @override
  MobileVerificationScreenState createState() =>
      MobileVerificationScreenState();
}

class MobileVerificationScreenState extends State<MobileVerificationScreen> {
  TextEditingController? _numberController;
  final FocusNode _numberFocus = FocusNode();
  String? _countryDialCode = '+880';

  @override
  void initState() {
    super.initState();
    _numberController = TextEditingController();
    _countryDialCode = CountryCode.fromCountryCode(
            Provider.of<SplashController>(context, listen: false)
                    .configModel
                    ?.countryCode ??
                'BD')
        .dialCode;
  }

  @override
  Widget build(BuildContext context) {
    final number = ModalRoute.of(context)!.settings.arguments ?? '';
    _numberController?.text = number as String;
    return Door(
      title: getTranslated('mobile_verification', context) ?? '',
      onBack:
          Navigator.canPop(context) ? () => Navigator.maybePop(context) : null,
      child: Consumer<AuthController>(
        builder: (context, authProvider, child) =>
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          CustomTextFieldWidget(
              showCodePicker: true,
              countryDialCode: _countryDialCode,
              onCountryChanged: (CountryCode countryCode) {
                _countryDialCode = countryCode.dialCode;
              },
              labelText: getTranslated('mobile_number', context),
              hintText: getTranslated('number_hint', context),
              controller: _numberController,
              focusNode: _numberFocus,
              isAmount: true,
              inputAction: TextInputAction.done,
              inputType: TextInputType.phone),
          const SizedBox(height: 24),
          CustomButton(
              isLoading: authProvider.isPhoneNumberVerificationButtonLoading,
              buttonText: getTranslated('continue', context),
              onTap: authProvider.isPhoneNumberVerificationButtonLoading
                  ? null
                  : () async {
                      String number = _countryDialCode ??
                          'BD${_numberController?.text.trim()}';
                      String numberChk = _numberController?.text.trim() ?? '';

                      if (numberChk.isEmpty) {
                        showCustomSnackBarWidget(
                            getTranslated('enter_phone_number', context),
                            context,
                            snackBarType: SnackBarType.warning);
                      } else {
                        authProvider
                            .sendOtpToPhone(number, widget.tempToken)
                            .then((value) async {
                          if (value.isSuccess) {
                            authProvider.updatePhone(number);
                            if (value.message == 'active') {
                              // Navigator.pushAndRemoveUntil(context, MaterialPageRoute(
                              //   builder: (_) => VerificationScreen(widget.tempToken,number,'', null, fromPage: FromPage.forgetPassword),
                              //   settings: RouteSettings(
                              //     arguments: number,
                              //   ),), (route) => false);
                            }
                          } else {
                            if (context.mounted) {
                              showCustomSnackBarWidget(
                                  getTranslated(
                                      'phone_number_already_exist', context),
                                  context,
                                  snackBarType: SnackBarType.error);
                            }
                          }
                        });
                      }
                    }),
        ]),
      ),
    );
  }
}
