import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/enums/from_page.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/number_checker_helper.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

class ForgetPasswordScreen extends StatefulWidget {
  const ForgetPasswordScreen({super.key});
  @override
  State<ForgetPasswordScreen> createState() => _ForgetPasswordScreenState();
}

class _ForgetPasswordScreenState extends State<ForgetPasswordScreen> {
  final TextEditingController _userInputController = TextEditingController();
  final GlobalKey<FormState> forgetFormKey = GlobalKey<FormState>();
  final ConfigModel config =
      Provider.of<SplashController>(Get.context!, listen: false).configModel!;
  late String? _countryCode =
      CountryCode.fromCountryCode(config.countryCode!).dialCode;

  static final RegExp _aNumber = RegExp(r'^[+-]?[0-9]+$');

  @override
  void initState() {
    super.initState();
    Provider.of<AuthController>(context, listen: false)
      ..clearVerificationMessage()
      ..setIsLoading = false
      ..setIsPhoneVerificationButttonLoading = false
      ..toggleIsNumberLogin(value: false, isUpdate: false);
  }

  @override
  void dispose() {
    _userInputController.dispose();
    super.dispose();
  }

  /// Whether the shop also sends a link by mail, as its settings say. A telephone gets its code either way.
  bool get _mayBeAMail => config.forgotPasswordVerification == 'email';

  bool _isAMail(String written) => _mayBeAMail && written.contains('@');

  /// Whether the shop can send a code to anywhere at all.
  bool get _sendsCodes {
    final ways = config.customerVerification;
    return config.forgotPasswordVerification != null &&
        config.forgotPasswordVerification != 'off' &&
        !(ways?.phone == 0 && ways?.firebase == 0 && ways?.email == 0);
  }

  void _tellNumberFromMail(String written, AuthController account) {
    final isNumber = _aNumber.hasMatch(written);
    if (isNumber != account.isNumberLogin &&
        (isNumber || written.isEmpty || written.contains('@'))) {
      account.toggleIsNumberLogin();
    }
  }

  String? _faultOf(String? written) {
    final number = (written ?? '').trim();
    if (_isAMail(number)) return ValidateCheck.validateEmail(number);
    if (number.isEmpty) return getTranslated('enter_email_or_phone', context);
    if (!NumberCheckerHelper.isNumber(number)) {
      return getTranslated('enter_phone_number', context);
    }
    return ValidateCheck.validatePhoneNoText(
        number, _countryCode, 'enter_phone_number');
  }

  Future<void> _sendTheCode(AuthController account) async {
    if (!_sendsCodes) {
      showCustomSnackBarWidget(
          getTranslated('forgot_password_configuration_is_not', context),
          context,
          snackBarType: SnackBarType.warning);
      return;
    }
    if (!(forgetFormKey.currentState?.validate() ?? false)) return;

    final written = _userInputController.text.trim();
    final isAMail = _isAMail(written);
    final userInput = isAMail ? written : _countryCode! + written;
    final answer = await account.forgetPassword(
        config: config,
        phoneOrEmail: userInput,
        type: isAMail ? 'email' : 'phone');
    if (answer == null) return;

    if (answer.isSuccess && !account.sendToEmail) {
      RouterHelper.getVerificationRoute(
          userInput: userInput,
          fromPage: FromPage.forgetPassword,
          action: RouteAction.push);
    } else if (mounted) {
      showCustomSnackBarWidget(answer.message, context,
          snackBarType:
              answer.isSuccess ? SnackBarType.success : SnackBarType.warning);
      if (answer.isSuccess) Navigator.maybePop(context);
    }
  }

  @override
  Widget build(BuildContext context) => Consumer<AuthController>(
        builder: (context, account, _) => ValueListenableBuilder(
          valueListenable: _userInputController,
          builder: (context, written, form) => Door(
            title: getTranslated('forget_password', context)!,
            note: getTranslated(
                _mayBeAMail
                    ? 'enter_email_or_phone'
                    : 'enter_phone_number_for_password_reset',
                context),
            object: LavkooScene.lock,
            opening: written.text.trim().length > 6 ? .4 : 0,
            onBack: () => Navigator.maybePop(context),
            child: form!,
          ),
          child: Form(
            key: forgetFormKey,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CustomTextFieldWidget(
                    countryDialCode:
                        account.isNumberLogin ? _countryCode : null,
                    showCodePicker: account.isNumberLogin,
                    onCountryChanged: (CountryCode value) =>
                        _countryCode = value.dialCode,
                    onChanged: (written) =>
                        _tellNumberFromMail(written, account),
                    controller: _userInputController,
                    inputType: _mayBeAMail
                        ? TextInputType.emailAddress
                        : TextInputType.number,
                    inputAction: TextInputAction.done,
                    labelText: getTranslated(
                        _mayBeAMail ? 'email/phone' : 'phone', context),
                    validator: _faultOf,
                  ),
                  const SizedBox(height: 18),
                  CustomButton(
                    isLoading: account.isLoading ||
                        account.isForgotPasswordLoading ||
                        account.resendButtonLoading,
                    buttonText: getTranslated(
                        _isAMail(_userInputController.text)
                            ? 'submit'
                            : 'get_otp',
                        context),
                    onTap: () => _sendTheCode(account),
                  ),
                ]),
          ),
        ),
      );
}
