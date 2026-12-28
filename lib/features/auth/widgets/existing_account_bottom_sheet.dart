import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/models/user_log_data.dart';
import 'package:syriapharmacy/features/profile/domain/models/profile_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

class ExistingAccountBottomSheet extends StatefulWidget {
  final ProfileModel profileModel;
  final String socialLoginMedium;
  final BuildContext con;
  const ExistingAccountBottomSheet(
      {super.key,
      required this.profileModel,
      required this.socialLoginMedium,
      required this.con});

  @override
  State<ExistingAccountBottomSheet> createState() =>
      _ExistingAccountBottomSheetState();
}

class _ExistingAccountBottomSheetState
    extends State<ExistingAccountBottomSheet> {
  Future<void> _answer(AuthController account, {required bool isMe}) async {
    if (account.isPhoneNumberVerificationButtonLoading) return;
    final known = widget.profileModel;

    Navigator.pop(widget.con);
    final (answer, tempToken) = await account.existingAccountCheck(
        email: known.email!,
        userResponse: isMe ? 1 : 0,
        medium: widget.socialLoginMedium);
    if (answer == null || !answer.isSuccess) return;

    if (answer.message == 'token') {
      account.saveUserEmailAndPassword(UserLogData(
          phoneNumber: known.phone, email: known.email, password: null));
      RouterHelper.getDashboardRoute(
          action: RouteAction.pushNamedAndRemoveUntil);
    } else if (answer.message == 'tempToken') {
      RouterHelper.getOtpRegistrationRoute(
          tempToken: tempToken!,
          userInput: known.email ?? '',
          userName: known.fullName,
          action: RouteAction.push);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final known = widget.profileModel;

    return LavkooSheet(
      picture: SizedBox.square(
        dimension: 104,
        child: LavkooPane(
          kind: PaneKind.lamp,
          outline: RoundOutline.all(52),
          padding: const EdgeInsets.all(5),
          child: ClipOval(
            child: LavkooPictureOrLetter(
                name: known.fullName,
                picture: known.imageFullUrl?.path,
                fit: BoxFit.cover),
          ),
        ),
      ),
      title: known.fullName,
      note: getTranslated('is_it_you', context),
      action: Consumer<AuthController>(builder: (context, account, _) {
        final isWorking = account.isPhoneNumberVerificationButtonLoading;

        return Column(mainAxisSize: MainAxisSize.min, children: [
          CustomButton(
              isLoading: isWorking,
              buttonText: getTranslated('yes_its_me', context),
              onTap: () => _answer(account, isMe: true)),
          const SizedBox(height: 10),
          CustomButton(
              isBorder: true,
              isLoading: isWorking,
              buttonText: getTranslated('no', context),
              onTap: () => _answer(account, isMe: false)),
        ]);
      }),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Text.rich(
          TextSpan(children: [
            TextSpan(text: getTranslated('it_looks_like_the_email', context)),
            TextSpan(
                text: ' \u2068${known.email}\u2069 ',
                style: textBold.copyWith(fontSize: 15, color: palette.text)),
            TextSpan(
                text: getTranslated('already_used_existing_account', context)),
          ]),
          textAlign: TextAlign.center,
          style: textRegular.copyWith(
              fontSize: 15, height: 1.6, color: palette.mutedText),
        ),
      ),
    );
  }
}
