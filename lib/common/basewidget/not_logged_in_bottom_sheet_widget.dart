import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/auth/screens/login_screen.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// Asked where a touch needs an account: the way in, over the page the customer stays on.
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
    Navigator.of(context).pop();
    if (!fromFavoriteButton!) {
      RouterHelper.getLoginRoute(
          action: RouteAction.push,
          fromPage: fromPage,
          onLoginSuccess: onLoginSuccess);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SizedBox(
        height: MediaQuery.sizeOf(context).height * .8,
        child: ClipRRect(
          borderRadius: BorderRadius.vertical(
              top: LavkooLook.of(context).stageCorners.topLeft),
          child: LoginScreen(
              showBackButton: false,
              fromPage: fromPage,
              onLoginSuccess: onLoginSuccess),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LavkooConfirm(
        scene: LavkooScene.lock,
        title: getTranslated('please_login', context)!,
        note: getTranslated('need_to_login', context),
        confirm: getTranslated('login', context)!,
        onConfirm: () => _signIn(context),
      );
}
