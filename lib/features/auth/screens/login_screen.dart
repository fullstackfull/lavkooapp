import 'package:country_code_picker/country_code_picker.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_textfield_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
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

  TextEditingController? _emailPhoneController;
  TextEditingController? _passwordController;
  GlobalKey<FormState>? _formKeyLogin;
  String? countryCode;

  @override
  void initState() {
    super.initState();
    _formKeyLogin = GlobalKey<FormState>();
    _emailPhoneController = TextEditingController();
    _passwordController = TextEditingController();

    final ConfigModel configModel =
        Provider.of<SplashController>(context, listen: false).configModel!;
    final AuthController authController =
        Provider.of<AuthController>(context, listen: false);

    authController.setIsLoading = false;
    authController.setIsPhoneVerificationButttonLoading = false;
    UserLogData? userData = authController.getUserData();
    authController.toggleIsNumberLoginScreenText(value: false, isUpdate: false);

    countryCode =
        CountryCode.fromCountryCode(configModel.countryCode!).dialCode;

    if (userData != null) {
      if (userData.email != null) {
        _emailPhoneController?.text = userData.email ?? '';
      } else if (userData.phoneNumber != null) {
        authController.toggleIsNumberLoginScreenText(isUpdate: false);
        countryCode = userData.countryCode ?? '';
        _emailPhoneController?.text = userData.phoneNumber ?? '';
      }
      _passwordController!.text = userData.password ?? '';
    }
  }

  @override
  void dispose() {
    _emailPhoneController!.dispose();
    _passwordController!.dispose();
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

  @override
  Widget build(BuildContext context) {
    final configModel =
        Provider.of<SplashController>(context, listen: false).configModel!;
    final option = configModel.customerLogin?.loginOption;
    final isLtr =
        Provider.of<LocalizationController>(context, listen: false).isLtr;

    if (configModel.customerLogin!.loginOption!.manualLogin == 0 &&
        configModel.customerLogin!.loginOption!.otpLogin == 0) {
      return OnlySocialLoginWidget(
          fromLogout: widget.fromLogout,
          fromPage: widget.fromPage,
          onLoginSuccess: widget.onLoginSuccess);
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          if (widget.fromLogout) {
            final authController =
                Provider.of<AuthController>(context, listen: false);
            if (!authController.isLoading) {
              RouterHelper.getDashboardRoute(
                  action: RouteAction.pushNamedAndRemoveUntil);
            }
          } else {
            Navigator.pop(context);
          }
        }
        return;
      },
      child: Door(
        title: getTranslated('sign_in', context) ?? 'Login',
        note: getTranslated('welcome_back', context),
        onBack: widget.showBackButton ? _leave : null,
        onClose: widget.showBackButton ? null : _leave,
        child: Consumer<AuthController>(
          builder: (context, authProvider, child) => Form(
            key: _formKeyLogin,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Selector<AuthController, bool>(
                  selector: (context, authProvider) =>
                      authProvider.isNumberLoginScreenText,
                  builder: (_, isNumberLogin, ___) {
                    return CustomTextFieldWidget(
                      countryDialCode: isNumberLogin ? countryCode : null,
                      showCodePicker: isNumberLogin,
                      onCountryChanged: (CountryCode value) {
                        countryCode = value.dialCode;
                      },
                      onChanged: (String text) {
                                                      final numberRegExp =
                                                          RegExp(
                                                              r'^[+]?[0-9]+$');

                                                      if (text.isEmpty &&
                                                          isNumberLogin) {
                                                        authProvider
                                                            .toggleIsNumberLoginScreenText();
                                                      }
                                                      if (text.startsWith(
                                                              numberRegExp) &&
                                                          !isNumberLogin) {
                                                        authProvider
                                                            .toggleIsNumberLoginScreenText();
                                                      }

                                                      final emailRegExp =
                                                          RegExp(r'@');

                                                      if (text.contains(
                                                              emailRegExp) &&
                                                          isNumberLogin) {
                                                        authProvider
                                                            .toggleIsNumberLoginScreenText();
                                                      }
                                                    },
                      isShowBorder: true,
                      focusNode: _emailNumberFocus,
                      nextFocus: _passwordFocus,
                      controller: _emailPhoneController,
                      inputType: TextInputType.name,
                      labelText: getTranslated('email/phone', context),
                      required: true,
                    );
                  },
                ),
                const SizedBox(height: 16),
                CustomTextFieldWidget(
                  hintText: getTranslated('password_hint', context),
                  labelText: getTranslated('password', context),
                  isShowBorder: true,
                  required: true,
                  isPassword: true,
                  showLabelText: false,
                  focusNode: _passwordFocus,
                  controller: _passwordController,
                  inputAction: TextInputAction.done,
                ),
                const SizedBox(height: 4),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    DoorTick(
                      isOn: authProvider.isActiveRememberMe,
                      onTap: () => authProvider.toggleRememberMe(),
                      label: getTranslated('remember', context)!,
                    ),
                    DoorWay(
                      go:
                          '${getTranslated('forget_password', context)!.replaceAll(RegExp('[?؟]'), '').trim()}${isLtr ? '?' : '؟'}',
                      isAlone: true,
                      onTap: () {
                        RouterHelper.getForgetPasswordScreenRoute();
                      },
                    ),
                  ],
                ),
                if (authProvider.loginErrorMessage!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  DoorTrouble(authProvider.loginErrorMessage ?? ''),
                ],
                const SizedBox(height: 14),
                CustomButton(
                  buttonText: getTranslated('sign_in', context),
                  isLoading: authProvider.isLoading,
                  onTap: () async {
                                                  String password =
                                                      _passwordController!.text
                                                          .trim();

                                                  if (_emailPhoneController!
                                                      .text.isEmpty) {
                                                    showCustomSnackBarWidget(
                                                        getTranslated(
                                                            'enter_email_or_phone',
                                                            context),
                                                        context,
                                                        snackBarType:
                                                            SnackBarType
                                                                .warning);
                                                  } else if (password.isEmpty) {
                                                    showCustomSnackBarWidget(
                                                        getTranslated(
                                                            'enter_password',
                                                            context),
                                                        context,
                                                        snackBarType:
                                                            SnackBarType
                                                                .warning);
                                                  } else if (password.length <
                                                      6) {
                                                    showCustomSnackBarWidget(
                                                        getTranslated(
                                                            'password_should_be',
                                                            context),
                                                        context,
                                                        snackBarType:
                                                            SnackBarType
                                                                .warning);
                                                  } else {
                                                    String userInput =
                                                        _emailPhoneController!
                                                            .text
                                                            .trim();
                                                    bool isNumber =
                                                        NumberCheckerHelper
                                                            .isNumber(
                                                                userInput);

                                                    if (isNumber) {
                                                      userInput = countryCode! +
                                                          userInput;
                                                    }

                                                    String type = isNumber
                                                        ? 'phone'
                                                        : 'email';

                                                    await authProvider
                                                        .login(
                                                            userInput,
                                                            password,
                                                            type,
                                                            FromPage.login,
                                                            toNavigateScreen:
                                                                widget.fromPage,
                                                            onLoginSuccess: widget
                                                                .onLoginSuccess)
                                                        .then((status) async {
                                                      if (status.isSuccess) {
                                                        if (authProvider
                                                            .isActiveRememberMe) {
                                                          authProvider
                                                              .saveUserEmailAndPassword(
                                                                  UserLogData(
                                                            countryCode:
                                                                countryCode,
                                                            phoneNumber:
                                                                isNumber
                                                                    ? userInput
                                                                    : null,
                                                            email: isNumber
                                                                ? null
                                                                : userInput,
                                                            password: password,
                                                          ));
                                                        } else {
                                                          // authProvider.clearUserLogData();
                                                        }
                                                        if (widget.fromPage ==
                                                                '/dashboard' &&
                                                            !widget
                                                                .showBackButton) {
                                                          Navigator.of(
                                                                  Get.context!)
                                                              .pop();
                                                          HomePage.loadData(
                                                              false);
                                                        }
                                                        authProvider.navigateToHome(
                                                            widget.fromPage,
                                                            widget
                                                                .onLoginSuccess);
                                                      }
                                                    });
                                                  }
                                                },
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
                      option?.otpLogin == 1 ? 'OR' : 'or_sign_in_with',
                      context)!),
                  SocialLoginWidget(
                      fromPage: widget.fromPage,
                      onLoginSuccess: widget.onLoginSuccess),
                ],
                const SizedBox(height: 14),
                DoorWay(
                  before: getTranslated('create_an_account', context)!,
                  go: getTranslated('signup_here', context)!,
                  onTap: () {
                    RouterHelper.getAuthScreenRoute(
                        fromLogout: widget.fromLogout,
                        fromPage: widget.fromPage,
                        onLoginSuccess: widget.onLoginSuccess);
                  },
                ),
                DoorAsGuest(
                  onTap: () => {
                    if (!authProvider.isLoading && widget.showBackButton)
                      {
                        authProvider.getGuestIdUrl(),
                        RouterHelper.getDashboardRoute(
                            page: 'home', action: RouteAction.pushReplacement)
                      },
                    if (!widget.showBackButton)
                      {
                        Navigator.of(context).pop(),
                      }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
