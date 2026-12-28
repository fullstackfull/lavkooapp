import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/garden_gate.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// In place of a page that belongs to an account: the shut gate of the garden, what is behind it, and the way in.
class NotLoggedInWidget extends StatelessWidget {
  final String? message;
  final String fromPage;
  final VoidCallback? onLoginSuccess;
  const NotLoggedInWidget(
      {super.key, this.message, required this.fromPage, this.onLoginSuccess});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final night = look.night;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: LavkooStage(
          padding: EdgeInsets.zero,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 18),
            const GardenGate(object: LavkooScene.lock),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 14),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(getTranslated('please_login', context)!,
                        style: tajawalBlack.copyWith(
                            fontSize: 24,
                            height: 1.35,
                            color: night.palette.text)),
                    const SizedBox(height: 6),
                    Text(message ?? getTranslated('need_to_login', context)!,
                        style: textRegular.copyWith(
                            fontSize: 15.5,
                            height: 1.6,
                            color: night.garden.secondInk)),
                    const SizedBox(height: 22),
                    CustomButton(
                      buttonText: getTranslated('login', context),
                      onTap: () => RouterHelper.getLoginRoute(
                          fromPage: fromPage, onLoginSuccess: onLoginSuccess),
                    ),
                    const SizedBox(height: 8),
                    CustomButton(
                      isBorder: true,
                      buttonText: getTranslated('back_to_home', context),
                      onTap: () => RouterHelper.getDashboardRoute(
                          action: RouteAction.push, page: 'home'),
                    ),
                  ]),
            ),
          ]),
        ),
      ),
    );
  }
}
