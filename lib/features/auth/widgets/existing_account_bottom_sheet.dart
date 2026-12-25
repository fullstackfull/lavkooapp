import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/domain/models/user_log_data.dart';
import 'package:syriapharmacy/features/profile/domain/models/profile_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:provider/provider.dart';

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
  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final quiet = textRegular.copyWith(
        fontSize: 15, height: 1.6, color: palette.mutedText);

    return LavkooSheet(
      picture: ClipOval(
        child: CustomImageWidget(
            image: widget.profileModel.image != null
                ? "${widget.profileModel.imageFullUrl?.path}"
                : '',
            fit: BoxFit.cover),
      ),
      title:
          "${widget.profileModel.fName} ${widget.profileModel.lName}\n${getTranslated('is_it_you', context)!}",
      action: Consumer<AuthController>(builder: (context, authProvider, child) {
        return Row(children: [
          Expanded(
            child: CustomButton(
              isBorder: true,
              isLoading: authProvider.isPhoneNumberVerificationButtonLoading,
              buttonText: getTranslated('no', context)!,
              onTap: () {
                if (authProvider.isPhoneNumberVerificationButtonLoading) {
                } else {
                  Navigator.pop(widget.con);
                  authProvider
                      .existingAccountCheck(
                          email: widget.profileModel.email!,
                          userResponse: 0,
                          medium: widget.socialLoginMedium)
                      .then((value) {
                    final (responseModel, tempToken) = value;
                    if (responseModel != null &&
                        responseModel.isSuccess &&
                        responseModel.message == 'token') {
                      authProvider.saveUserEmailAndPassword(
                        UserLogData(
                          phoneNumber: widget.profileModel.phone,
                          email: widget.profileModel.email,
                          password: null,
                        ),
                      );
                      RouterHelper.getDashboardRoute(
                          action: RouteAction.pushNamedAndRemoveUntil);
                    } else if (responseModel != null &&
                        responseModel.isSuccess &&
                        responseModel.message == 'tempToken') {
                      RouterHelper.getOtpRegistrationRoute(
                        tempToken: tempToken!,
                        userInput: widget.profileModel.email ?? '',
                        userName:
                            "${widget.profileModel.fName} ${widget.profileModel.lName}",
                        action: RouteAction.push,
                      );
                    }
                  });
                }
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: CustomButton(
              isLoading: authProvider.isPhoneNumberVerificationButtonLoading,
              buttonText: getTranslated('yes_its_me', context)!,
              onTap: () {
                if (authProvider.isPhoneNumberVerificationButtonLoading) {
                } else {
                  Navigator.pop(widget.con);
                  authProvider
                      .existingAccountCheck(
                          email: widget.profileModel.email!,
                          userResponse: 1,
                          medium: widget.socialLoginMedium)
                      .then((value) {
                    final (responseModel, tempToken) = value;
                    if (responseModel != null &&
                        responseModel.isSuccess &&
                        responseModel.message == 'token') {
                      authProvider.saveUserEmailAndPassword(
                        UserLogData(
                          phoneNumber: widget.profileModel.phone,
                          email: widget.profileModel.email,
                          password: null,
                        ),
                      );
                      RouterHelper.getDashboardRoute(
                          action: RouteAction.pushNamedAndRemoveUntil);
                    } else if (responseModel != null &&
                        responseModel.isSuccess &&
                        responseModel.message == 'tempToken') {
                      RouterHelper.getOtpRegistrationRoute(
                        tempToken: tempToken!,
                        userInput: widget.profileModel.email ?? '',
                        userName:
                            "${widget.profileModel.fName} ${widget.profileModel.lName}",
                        action: RouteAction.push,
                      );
                    }
                  });
                }
              },
            ),
          ),
        ]);
      }),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Text.rich(
          TextSpan(children: [
            TextSpan(text: getTranslated('it_looks_like_the_email', context)!),
            TextSpan(
                text: ' ${widget.profileModel.email} ',
                style: textBold.copyWith(fontSize: 15, color: palette.text)),
            TextSpan(
                text: getTranslated('already_used_existing_account', context)!),
          ]),
          textAlign: TextAlign.center,
          style: quiet,
        ),
      ),
    );
  }
}
