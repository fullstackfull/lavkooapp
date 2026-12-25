import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/auth/widgets/door.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/auth/controllers/google_login_controller.dart';
import 'package:syriapharmacy/features/auth/widgets/existing_account_bottom_sheet.dart';
import 'package:syriapharmacy/features/auth/widgets/social_login_widget.dart';
import 'package:syriapharmacy/features/profile/domain/models/profile_model.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/main.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:provider/provider.dart';

class OnlySocialLoginWidget extends StatefulWidget {
  final bool fromLogout;
  final String? fromPage;
  final VoidCallback? onLoginSuccess;
  const OnlySocialLoginWidget(
      {super.key, this.fromLogout = false, this.fromPage, this.onLoginSuccess});

  @override
  State<OnlySocialLoginWidget> createState() => _OnlySocialLoginWidgetState();
}

class _OnlySocialLoginWidgetState extends State<OnlySocialLoginWidget> {
  Future<void> route(
      bool isRoute,
      String? token,
      String? temporaryToken,
      ProfileModel? profileModel,
      String? errorMessage,
      String? loginMedium) async {
    if (isRoute) {
      if (token != null) {
        RouterHelper.getDashboardRoute(
            action: RouteAction.pushNamedAndRemoveUntil);
      } else if (temporaryToken != null && temporaryToken.isNotEmpty) {
        RouterHelper.getOtpRegistrationRoute(
          tempToken: temporaryToken,
          userInput:
              Provider.of<GoogleSignInController>(Get.context!, listen: false)
                      .googleAccount
                      ?.email ??
                  '',
          userName:
              Provider.of<GoogleSignInController>(Get.context!, listen: false)
                      .googleAccount
                      ?.displayName ??
                  '',
          action: RouteAction.pushNamedAndRemoveUntil,
        );
      } else if (profileModel != null) {
        showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor:
                Theme.of(context).primaryColor.withValues(alpha: 0),
            builder: (con) => ExistingAccountBottomSheet(
                  profileModel: profileModel,
                  socialLoginMedium: loginMedium!,
                  con: con,
                ));
      } else {
        showCustomSnackBarWidget(errorMessage, Get.context!,
            snackBarType: SnackBarType.error);
      }
    } else {
      showCustomSnackBarWidget(errorMessage, Get.context!,
          snackBarType: SnackBarType.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final socialLogin = Provider.of<SplashController>(context, listen: false)
        .configModel
        ?.customerLogin
        ?.socialMediaLoginOptions;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        Navigator.pop(context);
      },
      child: Door(
        title:
            "${getTranslated('on_boarding_title_one', context)!} ${AppConstants.appName}",
        onBack: Navigator.canPop(context) ? () => Navigator.pop(context) : null,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (socialLogin?.google == 1) ...[
            DoorElsewhere(
                image: Images.google,
                label: getTranslated('continue_with_google', context)!,
                onTap: () => googleLogin(
                    context, widget.fromPage, widget.onLoginSuccess)),
            const SizedBox(height: 12),
          ],
          if (socialLogin?.apple == 1 &&
              defaultTargetPlatform == TargetPlatform.iOS) ...[
            DoorElsewhere(
                image: Images.appleLogo,
                tint: LavkooLook.of(context).palette.text,
                label: getTranslated('continue_with_apple', context)!,
                onTap: () => appleLogin(
                    context, widget.fromPage, widget.onLoginSuccess)),
          ],
          DoorOr(getTranslated('OR', context)!),
          DoorAsGuest(
            onTap: () => {
              if (!Provider.of<AuthController>(context, listen: false)
                  .isLoading)
                {
                  Provider.of<AuthController>(context, listen: false)
                      .getGuestIdUrl(),
                  RouterHelper.getDashboardRoute(
                      action: RouteAction.pushNamedAndRemoveUntil),
                }
            },
          ),
        ]),
      ),
    );
  }
}
