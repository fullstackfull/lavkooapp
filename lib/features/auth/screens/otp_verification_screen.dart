import 'dart:async';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_asset_image_widget.dart';
import 'package:syriapharmacy/features/auth/domain/models/signup_model.dart';
import 'package:syriapharmacy/features/auth/domain/models/user_log_data.dart';
import 'package:syriapharmacy/features/auth/enums/from_page.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/email_checker_helper.dart';
import 'package:syriapharmacy/helper/number_checker_helper.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:provider/provider.dart';

class VerificationScreen extends StatefulWidget {
  final String? userInput;
  final FromPage fromPage;
  final bool fromDigitalProduct;
  final int? orderId;
  final String? session;
  final String? toNavigateScreen;
  final VoidCallback? onLoginSuccess;
  const VerificationScreen(this.userInput, this.fromPage,
      {super.key,
      this.session,
      this.fromDigitalProduct = false,
      this.orderId,
      this.toNavigateScreen,
      this.onLoginSuccess});

  @override
  State<VerificationScreen> createState() => _VerificationScreenState();
}

class _VerificationScreenState extends State<VerificationScreen> {
  Timer? _timer;
  int? _seconds = 0;

  bool? isPhone;

  @override
  void initState() {
    super.initState();
    isPhone = EmailCheckerHelper.isNotValid(widget.userInput.toString());
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.fromDigitalProduct) {
      _seconds = Provider.of<AuthController>(context, listen: false).resendTime;
    } else {
      _seconds = _secondsBeforeAnother();
    }
    if (_seconds! <= 0) {
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _seconds = _seconds! - 1;
      if (_seconds == 0) {
        timer.cancel();
      }
      setState(() {});
    });
  }

  int _secondsBeforeAnother() {
    return (isPhone! &&
            Provider.of<SplashController>(context, listen: false)
                    .configModel
                    ?.customerVerification
                    ?.firebase ==
                1)
        ? 30
        : Provider.of<SplashController>(context, listen: false)
                .configModel
                ?.otpResendTime ??
            1;
  }

  @override
  void dispose() {
    super.dispose();
    _timer?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    final isPhone = EmailCheckerHelper.isNotValid(widget.userInput.toString());
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final ConfigModel config =
        Provider.of<SplashController>(context, listen: false).configModel!;
    final bool isFirebaseOTP = config.customerVerification!.status == 1 &&
        config.customerVerification?.firebase == 1;
    final left = Duration(seconds: _seconds!.clamp(0, 86400));

    return Door(
      title: getTranslated(
          widget.fromDigitalProduct ? 'verify_otp' : 'otp_verification',
          context)!,
      onBack: () => Navigator.maybePop(context),
      picture: CustomAssetImageWidget(
          isPhone ? Images.phoneOtpSvg : Images.mailOtpSvg,
          height: 92,
          width: 92),
      child: Consumer<AuthController>(builder: (context, authProvider, child) {
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(getTranslated('we\'ve_sent_verification_code', context)!,
                  style: textRegular.copyWith(
                      fontSize: 15, height: 1.6, color: palette.mutedText)),
              // A number and an address are read from the left in every language.
              Directionality(
                textDirection: TextDirection.ltr,
                child: Align(
                  alignment: Directionality.of(context) == TextDirection.rtl
                      ? Alignment.centerRight
                      : Alignment.centerLeft,
                  child: Text(widget.userInput ?? '',
                      style:
                          textBold.copyWith(fontSize: 16, color: palette.text)),
                ),
              ),
              const SizedBox(height: 26),
              Directionality(
                textDirection: TextDirection.ltr,
                child: PinCodeTextField(
                    length: widget.fromDigitalProduct ? 4 : 6,
                    appContext: context,
                    obscureText: false,
                    showCursor: true,
                    cursorColor: palette.accent,
                    keyboardType: TextInputType.number,
                    animationType: AnimationType.fade,
                    pinTheme: PinTheme(
                        shape: PinCodeFieldShape.box,
                        fieldHeight: 54,
                        fieldWidth: 46,
                        borderWidth: 1.5,
                        borderRadius: look.inputCorners,
                        selectedColor: palette.accent,
                        selectedFillColor: palette.surface,
                        inactiveFillColor: palette.surface,
                        inactiveColor: palette.border,
                        activeColor: palette.accent,
                        activeFillColor: palette.surface),
                    textStyle:
                        textBold.copyWith(fontSize: 20, color: palette.text),
                    animationDuration: LavkooMotion.of(context).duration,
                    backgroundColor: Colors.transparent,
                    enableActiveFill: true,
                    onChanged: authProvider.updateVerificationCode,
                    beforeTextPaste: (text) {
                      return true;
                    }),
              ),
              const SizedBox(height: 14),
              if (widget.fromDigitalProduct)
                CustomButton(
                    buttonText: getTranslated('verify', context),
                    onTap: () {
                      Provider.of<OrderDetailsController>(context,
                              listen: false)
                          .verifyDigitalProductOtp(
                              orderId: widget.orderId!,
                              otp: authProvider.verificationCode)
                          .then((value) {
                        if (value.response?.statusCode == 200) {
                          if (context.mounted && value.response!.data is! Map) {
                            Navigator.of(context).pop();
                          }
                        } else {
                          if (context.mounted) {
                            showCustomSnackBarWidget(
                                getTranslated('input_valid_otp', context),
                                context,
                                snackBarType: SnackBarType.warning);
                          }
                        }
                      });
                    }),
              if (!widget.fromDigitalProduct)
                CustomButton(
                  buttonText: getTranslated('verify', context),
                  isLoading:
                      authProvider.isPhoneNumberVerificationButtonLoading,
                  onTap: authProvider.isEnableVerificationCode &&
                          !authProvider.resendButtonLoading &&
                          !authProvider.isPhoneNumberVerificationButtonLoading
                      ? () {
                          if (widget.fromPage == FromPage.login) {
                            if (config.customerVerification!.status == 1) {
                              if (isPhone && isFirebaseOTP) {
                                authProvider.firebaseOtpLogin(
                                  phoneNumber: widget.userInput ?? '',
                                  session: '${widget.session}',
                                  otp: authProvider.verificationCode,
                                );
                              } else if (isPhone &&
                                  config.customerVerification?.phone == 1) {
                                authProvider
                                    .verifyPhone(widget.userInput ?? '', '')
                                    .then((value) {
                                  if (value.isSuccess && context.mounted) {
                                    authProvider.navigateToHome(
                                        widget.toNavigateScreen,
                                        widget.onLoginSuccess);
                                  }
                                });
                              } else if (!isPhone &&
                                  config.customerVerification?.email == 1) {
                                authProvider
                                    .verifyEmail(widget.userInput ?? '')
                                    .then((value) {
                                  if (value.isSuccess && context.mounted) {
                                    authProvider.navigateToHome(
                                        widget.toNavigateScreen,
                                        widget.onLoginSuccess);
                                  }
                                });
                              }
                            }
                          } else if (widget.fromPage == FromPage.otpLogin) {
                            if (config.customerVerification?.firebase == 1) {
                              authProvider.firebaseOtpLogin(
                                  phoneNumber: widget.userInput ?? '',
                                  session: authProvider.verificationID ?? '',
                                  otp: authProvider.verificationCode,
                                  toNavigateScreen: widget.toNavigateScreen,
                                  onLoginSuccess: widget.onLoginSuccess);
                            } else {
                              authProvider
                                  .verifyPhoneForOtp(widget.userInput ?? '')
                                  .then((value) {
                                final (responseModel, tempToken) = value;
                                if ((responseModel != null &&
                                        responseModel.isSuccess) &&
                                    tempToken == null) {
                                  if (authProvider.isActiveRememberMe) {
                                    String userCountryCode =
                                        NumberCheckerHelper.getCountryCode(
                                            widget.userInput)!;

                                    authProvider
                                        .saveUserEmailAndPassword(UserLogData(
                                      countryCode: userCountryCode,
                                      phoneNumber: widget.userInput
                                          ?.substring(userCountryCode.length),
                                      email: null,
                                      password: null,
                                    ));
                                  } else {
                                    authProvider.clearUserEmailAndPassword();
                                  }
                                  if (context.mounted) {
                                    authProvider.navigateToHome(
                                        widget.toNavigateScreen,
                                        widget.onLoginSuccess);
                                  }
                                } else if ((responseModel != null &&
                                        responseModel.isSuccess) &&
                                    tempToken != null) {
                                  if (context.mounted) {
                                    RouterHelper.getOtpRegistrationRoute(
                                      tempToken: tempToken,
                                      userInput: widget.userInput ?? '',
                                      action: RouteAction.push,
                                      toNavigateScreen: widget.toNavigateScreen,
                                      onLoginSuccess: widget.onLoginSuccess,
                                    );
                                  }
                                }
                              });
                            }
                          } else if (widget.fromPage == FromPage.profile) {
                            String type = isPhone ? 'phone' : 'email';
                            authProvider
                                .verifyProfileInfo(widget.userInput!, type)
                                .then((value) {
                              if (value.isSuccess && context.mounted) {
                                RouterHelper.getProfileScreen1Route(
                                    action:
                                        RouteAction.pushNamedAndRemoveUntil);
                              }
                            });
                          } else {
                            if (isFirebaseOTP && isPhone) {
                              authProvider.firebaseOtpLogin(
                                phoneNumber: widget.userInput ?? '',
                                session: '${widget.session}',
                                otp: authProvider.verificationCode,
                                isForgetPassword: true,
                              );
                            } else {
                              authProvider
                                  .verifyToken(widget.userInput ?? '')
                                  .then((value) {
                                if (value.isSuccess && context.mounted) {
                                  RouterHelper.getResetPasswordRoute(
                                    mobileNumber: widget.userInput ?? '',
                                    otp: authProvider.verificationCode,
                                    action: RouteAction.push,
                                  );
                                } else {
                                  if (context.mounted) {
                                    showCustomSnackBarWidget(
                                        value.message!, context,
                                        snackBarType: SnackBarType.warning);
                                  }
                                }
                              });
                            }
                          }
                        }
                      : null,
                ),
              const SizedBox(height: 14),
              if (_seconds! <= 0)
                authProvider.resendButtonLoading
                    ? const Center(
                        child: SizedBox.square(
                            dimension: 24,
                            child: CircularProgressIndicator(strokeWidth: 2)))
                    : DoorWay(
                        before:
                            getTranslated('i_didnt_receive_the_code', context)!,
                        go: (getTranslated('resend_code', context) ?? '')
                            .trim(),
                        onTap: () async {
                          if (widget.fromDigitalProduct) {
                            final orders =
                                context.read<OrderDetailsController>();
                            final answer = await orders.resentDigitalProductOtp(
                                orderId: widget.orderId!);
                            if (mounted &&
                                answer.response?.statusCode == 200) {
                              _startTimer();
                              setState(() {});
                            }
                          } else if (widget.fromPage !=
                              FromPage.forgetPassword) {
                            await authProvider.sendVerificationCode(
                                config,
                                SignUpModel(
                                  phone: widget.userInput,
                                  email: widget.userInput,
                                ),
                                type: isPhone ? 'phone' : 'email',
                                fromPage: FromPage.verification,
                                isResend: true);
                            _startTimer();
                          } else {
                            _startTimer();
                            await authProvider
                                .forgetPassword(
                                    config: config,
                                    phoneOrEmail: widget.userInput ?? '',
                                    type: isPhone ? 'phone' : 'email',
                                    isResend: true)
                                .then((value) {
                              if (value!.isSuccess && context.mounted) {
                                showCustomSnackBarWidget(
                                    getTranslated(
                                        'resend_code_successful', context),
                                    context,
                                    snackBarType: SnackBarType.warning);
                              } else {
                                if (context.mounted) {
                                  showCustomSnackBarWidget(
                                      value.message!, context,
                                      snackBarType: SnackBarType.warning);
                                }
                              }
                            });
                          }
                        }),
              if (_seconds! > 0)
                Text(
                    '${getTranslated('resend_code', context)!.trim()} '
                    '${getTranslated('after', context)} '
                    '${left.inMinutes.toString().padLeft(2, '0')}:'
                    '${(left.inSeconds % 60).toString().padLeft(2, '0')}',
                    textAlign: TextAlign.center,
                    style: textRegular.copyWith(
                        fontSize: 14, color: palette.mutedText)),
            ]);
      }),
    );
  }
}
