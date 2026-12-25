import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/common/basewidget/custom_app_bar_widget.dart';
import 'package:syriapharmacy/common/basewidget/not_loggedin_widget.dart';
import 'package:provider/provider.dart';

class CustomExpandedAppBarWidget extends StatelessWidget {
  final String? title;
  final Widget child;
  final Widget? bottomChild;
  final bool isGuestCheck;
  const CustomExpandedAppBarWidget(
      {super.key,
      required this.title,
      required this.child,
      this.bottomChild,
      this.isGuestCheck = false});

  @override
  Widget build(BuildContext context) {
    bool isGuestMode =
        !Provider.of<AuthController>(context, listen: false).isLoggedIn();

    return _worn(context, isGuestMode);
  }

  /// In a look the page is an ordinary one: the same bar as every other, and the page below it.
  Widget _worn(BuildContext context, bool isGuestMode) => Scaffold(
        appBar: CustomAppBar(
          title: title,
          onBackPressed: () {
            Provider.of<SplashController>(context, listen: false)
                .setFromSetting(false);
            Navigator.pop(context);
          },
        ),
        floatingActionButton: isGuestCheck && isGuestMode ? null : bottomChild,
        body: isGuestCheck && isGuestMode
            ? const NotLoggedInWidget(fromPage: RouterHelper.settingsScreen)
            : child,
      );
}
