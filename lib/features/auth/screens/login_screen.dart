import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/models/user_log_data.dart';
import 'package:syriapharmacy/features/auth/enums/from_page.dart';
import 'package:syriapharmacy/features/auth/widgets/only_social_login_widget.dart';
import 'package:syriapharmacy/features/auth/widgets/social_login_widget.dart';
import 'package:syriapharmacy/features/home/screens/home_screens.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/number_checker_helper.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/helper/velidate_check.dart';
import 'package:syriapharmacy/localization/controllers/localization_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:provider/provider.dart';

class LoginScreen extends StatefulWidget {
  final bool fromLogout;
  final bool showBackButton;
  final String? fromPage;
  final VoidCallback? onLoginSuccess;
  const LoginScreen(
      {super.key,
      this.fromLogout = false,
      this.fromPage,
      this.onLoginSuccess,
      this.showBackButton = true});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final FocusNode _emailNumberFocus = FocusNode();
  final FocusNode _passwordFocus = FocusNode();
  final TextEditingController _emailPhoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final GlobalKey<FormState> _formKeyLogin = GlobalKey<FormState>();
  String? countryCode;

  static final RegExp _aNumber = RegExp(r'^[+]?[0-9]+$');

  @override
  void initState() {
    super.initState();
    final ConfigModel configModel =
        Provider.of<SplashController>(context, listen: false).configModel!;
    final AuthController authController =
        Provider.of<AuthController>(context, listen: false);

    authController.setIsLoading = false;
    authController.setIsPhoneVerificationButttonLoading = false;
    authController.toggleIsNumberLoginScreenText(value: false, isUpdate: false);
    countryCode =
        CountryCode.fromCountryCode(configModel.countryCode!).dialCode;

    final UserLogData? remembered = authController.getUserData();
    if (remembered == null) return;
    if (remembered.email != null) {
      _emailPhoneController.text = remembered.email!;
    } else if (remembered.phoneNumber != null) {
      authController.toggleIsNumberLoginScreenText(isUpdate: false);
      countryCode = remembered.countryCode ?? '';
      _emailPhoneController.text = _withoutCode(remembered.phoneNumber!);
    }
  }

  /// The code of the country stands beside the field. An older release remembered the number with it.
  String _withoutCode(String number) => number.startsWith(countryCode ?? '')
      ? number.substring((countryCode ?? '').length)
      : number;

  @override
  void dispose() {
    _emailPhoneController.dispose();
    _passwordController.dispose();
    _emailNumberFocus.dispose();
    _passwordFocus.dispose();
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

  /// A telephone number is written behind the code of its country, an address of mail without one.
  void _tellNumberFromMail(String written, AuthController account) {
    final isShownAsNumber = account.isNumberLoginScreenText;
    final isNumber = _aNumber.hasMatch(written);
    if (isNumber != isShownAsNumber &&
        (isNumber || written.isEmpty || written.contains('@'))) {
      account.toggleIsNumberLoginScreenText();
    }
  }

  Future<void> _signIn(AuthController account) async {
    if (!(_formKeyLogin.currentState?.validate() ?? false)) return;

    final password = _passwordController.text.trim();
    final written = _emailPhoneController.text.trim();
    final isNumber = NumberCheckerHelper.isNumber(written);
    final userInput = isNumber ? countryCode! + written : written;

    final status = await account.login(
        userInput, password, isNumber ? 'phone' : 'email', FromPage.login,
        toNavigateScreen: widget.fromPage,
        onLoginSuccess: widget.onLoginSuccess);
    if (!status.isSuccess) return;

    if (account.isActiveRememberMe) {
      account.saveUserEmailAndPassword(UserLogData(
        countryCode: countryCode,
        phoneNumber: isNumber ? written : null,
        email: isNumber ? null : written,
      ));
    }
    if (widget.fromPage == '/dashboard' && !widget.showBackButton) {
      Navigator.of(Get.context!).pop();
      HomePage.loadData(false);
    }
    account.navigateToHome(widget.fromPage, widget.onLoginSuccess);
  }

  void _lookRoundAsGuest(AuthController account) {
    if (!widget.showBackButton) {
      Navigator.of(context).pop();
    } else if (!account.isLoading) {
      account.getGuestIdUrl();
      RouterHelper.getDashboardRoute(
          page: 'home', action: RouteAction.pushReplacement);
    }
  }

  @override
  Widget build(BuildContext context) {
    final configModel =
        Provider.of<SplashController>(context, listen: false).configModel!;
    final option = configModel.customerLogin?.loginOption;

    if (option?.manualLogin == 0 && option?.otpLogin == 0) {
      return OnlySocialLoginWidget(
          fromLogout: widget.fromLogout,
          fromPage: widget.fromPage,
          onLoginSuccess: widget.onLoginSuccess);
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (widget.fromLogout && context.read<AuthController>().isLoading) {
          return;
        }
        _leave();
      },
      child: Consumer<AuthController>(
        builder: (context, account, _) => ListenableBuilder(
          listenable:
              Listenable.merge([_emailPhoneController, _passwordController]),
          builder: (context, form) => Door(
            title: getTranslated('sign_in', context)!,
            note: getTranslated('welcome_back', context),
            opening: [_emailPhoneController, _passwordController]
                    .where((field) => field.text.trim().length > 5)
                    .length /
                2,
            onBack: widget.showBackButton ? _leave : null,
            onClose: widget.showBackButton ? null : _leave,
            child: form!,
          ),
          child: _form(account, option),
        ),
      ),
    );
  }

  Widget _form(AuthController account, LoginOption? option) {
    final question =
        Provider.of<LocalizationController>(context, listen: false).isLtr
            ? '?'
            : '؟';

    return Form(
      key: _formKeyLogin,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CustomTextFieldWidget(
            countryDialCode:
                account.isNumberLoginScreenText ? countryCode : null,
            showCodePicker: account.isNumberLoginScreenText,
            onCountryChanged: (CountryCode value) =>
                countryCode = value.dialCode,
            onChanged: (written) => _tellNumberFromMail(written, account),
            focusNode: _emailNumberFocus,
            nextFocus: _passwordFocus,
            controller: _emailPhoneController,
            inputType: TextInputType.emailAddress,
            labelText: getTranslated('email/phone', context),
            validator: (written) => ValidateCheck.validateEmptyText(
                written, 'enter_email_or_phone'),
          ),
          const SizedBox(height: 12),
          CustomTextFieldWidget(
            labelText: getTranslated('password', context),
            isPassword: true,
            focusNode: _passwordFocus,
            controller: _passwordController,
            inputAction: TextInputAction.done,
            validator: _faultOfPassword,
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DoorTick(
                isOn: account.isActiveRememberMe,
                onTap: account.toggleRememberMe,
                label: getTranslated('remember', context)!,
              ),
              DoorWay(
                go: '${getTranslated('forget_password', context)!.replaceAll(RegExp('[?؟]'), '').trim()}$question',
                isAlone: true,
                onTap: () => RouterHelper.getForgetPasswordScreenRoute(),
              ),
            ],
          ),
          if (account.loginErrorMessage!.isNotEmpty) ...[
            const SizedBox(height: 8),
            DoorTrouble(account.loginErrorMessage!),
          ],
          const SizedBox(height: 12),
          CustomButton(
            buttonText: getTranslated('sign_in', context),
            isLoading: account.isLoading,
            onTap: () => _signIn(account),
          ),
          if (option?.otpLogin == 1) ...[
            const SizedBox(height: 10),
            CustomButton(
              isBorder: true,
              buttonText:
                  '${getTranslated('sign_in_with', context)} ${getTranslated('otp', context)}',
              onTap: () => RouterHelper.getOtpLoginRoute(
                  toNavigateScreen: widget.fromPage,
                  onLoginSuccess: widget.onLoginSuccess),
            ),
          ],
          if (option?.socialMediaLogin == 1) ...[
            DoorOr(getTranslated(
                option?.otpLogin == 1 ? 'OR' : 'or_sign_in_with', context)!),
            SocialLoginWidget(
                fromPage: widget.fromPage,
                onLoginSuccess: widget.onLoginSuccess),
          ],
          const SizedBox(height: 14),
          DoorWay(
            before: getTranslated('create_an_account', context)!,
            go: getTranslated('signup_here', context)!,
            onTap: () => RouterHelper.getAuthScreenRoute(
                fromLogout: widget.fromLogout,
                fromPage: widget.fromPage,
                onLoginSuccess: widget.onLoginSuccess),
          ),
          DoorAsGuest(onTap: () => _lookRoundAsGuest(account)),
        ],
      ),
    );
  }

  String? _faultOfPassword(String? written) {
    final length = (written ?? '').trim().length;
    if (length >= 6) return null;
    return getTranslated(
        length == 0 ? 'enter_password' : 'password_should_be', context);
  }
}
