import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/features/auth/screens/login_screen.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/dimensions.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:lottie/lottie.dart';

class NotLoggedInBottomSheetWidget extends StatelessWidget {
  final String? fromPage;
  final bool? fromFavoriteButton;
  final VoidCallback? onLoginSuccess;
  const NotLoggedInBottomSheetWidget(
      {super.key,
      this.fromPage,
      this.onLoginSuccess,
      this.fromFavoriteButton = false});

  void _signIn(BuildContext context) {
    if (fromFavoriteButton!) {
      Navigator.of(context).pop();

      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (context) {
          return Container(
            height: MediaQuery.of(context).size.height * 0.8,
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(Dimensions.radiusLarge),
              ),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(Dimensions.radiusLarge),
              ),
              child: LoginScreen(
                  showBackButton: false,
                  fromPage: fromPage,
                  onLoginSuccess: onLoginSuccess),
            ),
          );
        },
      );
    } else {
      Navigator.of(context).pop();
      RouterHelper.getLoginRoute(
          action: RouteAction.push,
          fromPage: fromPage,
          onLoginSuccess: onLoginSuccess);
    }
  }

  @override
  Widget build(BuildContext context) {
    return LavkooConfirm(
      picture: Lottie.asset('assets/lottie/login_required.json',
          controller: LavkooMotion.stillFrame(context)),
      title: getTranslated('please_login', context)!,
      note: getTranslated('need_to_login', context),
      confirm: getTranslated('login', context)!,
      onConfirm: () => _signIn(context),
    );
  }
}
