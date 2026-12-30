import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/models/signup_model.dart';
import 'package:syriapharmacy/features/auth/domain/models/user_log_data.dart';
import 'package:syriapharmacy/features/auth/enums/from_page.dart';
import 'package:syriapharmacy/features/auth/widgets/code_niches.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
import 'package:syriapharmacy/theme/experience/garden_gate.dart';
import 'package:syriapharmacy/features/order_details/controllers/order_details_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/features/splash/domain/models/config_model.dart';
import 'package:syriapharmacy/helper/email_checker_helper.dart';
import 'package:syriapharmacy/helper/number_checker_helper.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_rings.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_shake.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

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
  int _seconds = 0;
  int _refusals = 0;
  int _written = 0;

  late final bool isPhone =
      EmailCheckerHelper.isNotValid(widget.userInput.toString());
  late final ConfigModel config =
      Provider.of<SplashController>(context, listen: false).configModel!;

  bool get _isFirebase => config.customerVerification?.firebase == 1;

  /// The most a code of the shop has.
  static const int _digits = 6;

  /// A bought file has a code of four. Everywhere else four is a code that is not written to the end, and sending it counts as a wrong try.
  int get _fewest => widget.fromDigitalProduct ? 4 : _digits;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _seconds = widget.fromDigitalProduct
        ? Provider.of<AuthController>(context, listen: false).resendTime
        : isPhone && _isFirebase
            ? 30
            : config.otpResendTime ?? 1;
    if (_seconds <= 0) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => _seconds--);
      if (_seconds <= 0) timer.cancel();
    });
  }

  void _comeIn(AuthController account) =>
      account.navigateToHome(widget.toNavigateScreen, widget.onLoginSuccess);

  void _refuse([String? words]) {
    if (!mounted) return;
    setState(() => _refusals++);
    if (words == null) return;
    showCustomSnackBarWidget(words, context,
        snackBarType: SnackBarType.warning);
  }

  Future<void> _verify(AuthController account) async {
    if (widget.fromDigitalProduct) return _openTheFiles(account);

    switch (widget.fromPage) {
      case FromPage.login:
        return _verifyAccount(account);
      case FromPage.otpLogin:
        return _signInByCode(account);
      case FromPage.profile:
        final answer = await account.verifyProfileInfo(
            widget.userInput!, isPhone ? 'phone' : 'email');
        if (!answer.isSuccess) return _refuse();
        if (mounted) {
          RouterHelper.getProfileScreen1Route(
              action: RouteAction.pushNamedAndRemoveUntil);
        }
      default:
        return _allowNewPassword(account);
    }
  }

  Future<void> _openTheFiles(AuthController account) async {
    final answer =
        await Provider.of<OrderDetailsController>(context, listen: false)
            .verifyDigitalProductOtp(
                orderId: widget.orderId!, otp: account.verificationCode);
    if (!mounted) return;
    if (answer.response?.statusCode != 200) {
      _refuse(getTranslated('input_valid_otp', context));
    } else if (answer.response!.data is! Map) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _verifyAccount(AuthController account) async {
    final ways = config.customerVerification!;
    if (ways.status != 1) return;

    if (isPhone && _isFirebase) {
      await account.firebaseOtpLogin(
          phoneNumber: widget.userInput ?? '',
          session: '${widget.session}',
          otp: account.verificationCode);
    } else if (isPhone ? ways.phone == 1 : ways.email == 1) {
      final answer = isPhone
          ? await account.verifyPhone(widget.userInput ?? '', '')
          : await account.verifyEmail(widget.userInput ?? '');
      if (!answer.isSuccess) return _refuse();
      if (mounted) _comeIn(account);
    }
  }

  Future<void> _signInByCode(AuthController account) async {
    if (_isFirebase) {
      await account.firebaseOtpLogin(
          phoneNumber: widget.userInput ?? '',
          session: account.verificationID ?? '',
          otp: account.verificationCode,
          toNavigateScreen: widget.toNavigateScreen,
          onLoginSuccess: widget.onLoginSuccess);
      return;
    }
    final (answer, tempToken) =
        await account.verifyPhoneForOtp(widget.userInput ?? '');
    if (answer == null || !answer.isSuccess) return _refuse();

    if (tempToken != null) {
      if (!mounted) return;
      RouterHelper.getOtpRegistrationRoute(
        tempToken: tempToken,
        userInput: widget.userInput ?? '',
        action: RouteAction.push,
        toNavigateScreen: widget.toNavigateScreen,
        onLoginSuccess: widget.onLoginSuccess,
      );
      return;
    }
    if (account.isActiveRememberMe) {
      final country = NumberCheckerHelper.getCountryCode(widget.userInput)!;
      account.saveUserEmailAndPassword(UserLogData(
        countryCode: country,
        phoneNumber: widget.userInput?.substring(country.length),
        email: null,
      ));
    } else {
      account.clearUserEmailAndPassword();
    }
    if (mounted) _comeIn(account);
  }

  Future<void> _allowNewPassword(AuthController account) async {
    if (_isFirebase && isPhone) {
      await account.firebaseOtpLogin(
          phoneNumber: widget.userInput ?? '',
          session: '${widget.session}',
          otp: account.verificationCode,
          isForgetPassword: true);
      return;
    }
    final answer = await account.verifyToken(widget.userInput ?? '');
    if (!answer.isSuccess) return _refuse(answer.message!);
    if (mounted) {
      RouterHelper.getResetPasswordRoute(
          mobileNumber: widget.userInput ?? '',
          otp: account.verificationCode,
          action: RouteAction.push);
    }
  }

  Future<void> _sendAgain(AuthController account) async {
    if (widget.fromDigitalProduct) {
      final answer = await context
          .read<OrderDetailsController>()
          .resentDigitalProductOtp(orderId: widget.orderId!);
      if (!mounted || answer.response?.statusCode != 200) return;
      setState(_startTimer);
    } else if (widget.fromPage != FromPage.forgetPassword) {
      await account.sendVerificationCode(
          config, SignUpModel(phone: widget.userInput, email: widget.userInput),
          type: isPhone ? 'phone' : 'email',
          fromPage: FromPage.verification,
          isResend: true);
      if (mounted) setState(_startTimer);
    } else {
      setState(_startTimer);
      final answer = await account.forgetPassword(
          config: config,
          phoneOrEmail: widget.userInput ?? '',
          type: isPhone ? 'phone' : 'email',
          isResend: true);
      if (answer == null || !mounted) return;
      showCustomSnackBarWidget(
          answer.isSuccess
              ? getTranslated('resend_code_successful', context)
              : answer.message!,
          context,
          snackBarType:
              answer.isSuccess ? SnackBarType.success : SnackBarType.warning);
    }
  }

  @override
  Widget build(BuildContext context) => Consumer<AuthController>(
        builder: (context, account, _) => DoorNight(
          isNightBelow: true,
          child: ConstrainedBox(
            constraints:
                BoxConstraints(minHeight: MediaQuery.sizeOf(context).height),
            child: LavkooStage(
              outline: const ScreenOutline(),
              padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
              child: Column(children: [
                DoorSign(onBack: () => Navigator.maybePop(context)),
                GardenGate(opening: min(1, _written / _fewest)),
                Builder(builder: (context) => _code(context, account)),
              ]),
            ),
          ),
        ),
      );

  Widget _code(BuildContext context, AuthController account) {
    final palette = LavkooLook.of(context).palette;
    final isAsking = account.isPhoneNumberVerificationButtonLoading;
    final canAsk = widget.fromDigitalProduct ||
        (account.isEnableVerificationCode &&
            !account.resendButtonLoading &&
            !isAsking);

    return Padding(
      padding: EdgeInsets.fromLTRB(
          22, 14, 22, 24 + MediaQuery.paddingOf(context).bottom),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(
          header: true,
          child: Text(
              getTranslated(
                  widget.fromDigitalProduct ? 'verify_otp' : 'otp_verification',
                  context)!,
              textAlign: TextAlign.center,
              style: tajawalBlack.copyWith(
                  fontSize: 28, height: 1.3, color: palette.text)),
        ),
        const SizedBox(height: 6),
        Text(getTranslated('we\'ve_sent_verification_code', context)!,
            textAlign: TextAlign.center,
            style: textRegular.copyWith(
                fontSize: 15, height: 1.6, color: palette.mutedText)),
        // A number and an address are read from the left in every language.
        Text(widget.userInput ?? '',
            textDirection: TextDirection.ltr,
            textAlign: TextAlign.center,
            style: textBold.copyWith(fontSize: 17, color: palette.text)),
        const SizedBox(height: 26),
        LavkooShake(
          refusals: _refusals,
          child: CodeNiches(
              digits: _digits,
              onChanged: (code) {
                account.updateVerificationCode(code, fewest: _fewest);
                setState(() => _written = code.length);
              }),
        ),
        const SizedBox(height: 18),
        CustomButton(
            buttonText: getTranslated('verify', context),
            isLoading: !widget.fromDigitalProduct && isAsking,
            onTap: canAsk ? () => _verify(account) : null),
        const SizedBox(height: 10),
        if (_seconds > 0)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
                '${getTranslated('resend_code', context)!.trim()} '
                '${getTranslated('after', context)} $_left',
                textAlign: TextAlign.center,
                style: textRegular.copyWith(
                    fontSize: 15, color: palette.mutedText)),
          )
        else if (account.resendButtonLoading)
          const Center(child: LavkooRings(width: 46))
        else
          DoorWay(
              before: getTranslated('i_didnt_receive_the_code', context)!,
              go: getTranslated('resend_code', context)!.trim(),
              onTap: () => _sendAgain(account)),
      ]),
    );
  }

  String get _left => '${(_seconds ~/ 60).toString().padLeft(2, '0')}:'
      '${(_seconds % 60).toString().padLeft(2, '0')}';
}
