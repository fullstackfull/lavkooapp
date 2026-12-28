import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_arch.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/more/widgets/account_purse.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/profile/domain/models/profile_model.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_night.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Whose account it is: their portrait under the lamp, and before it what they keep here. A guest finds the way in.
class ProfileInfoSectionWidget extends StatelessWidget {
  const ProfileInfoSectionWidget({super.key});

  static const double _overlap = 46;

  @override
  Widget build(BuildContext context) {
    if (!context.watch<AuthController>().isLoggedIn()) return const _WayIn();

    final config = context.watch<SplashController>().configModel;
    final hasPurse =
        config?.walletStatus == 1 || config?.loyaltyPointStatus == 1;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
      child: Stack(children: [
        Positioned.fill(
          bottom: hasPurse ? _overlap : 0,
          child: const LavkooStage(
              light: StageLight(at: .2, spread: .6, strength: .9),
              child: SizedBox.expand()),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          LavkooNight(
              child:
                  _Portrait(context.watch<ProfileController>().userInfoModel)),
          if (hasPurse)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: AccountPurse(
                  hasWallet: config?.walletStatus == 1,
                  hasPoints: config?.loyaltyPointStatus == 1),
            ),
        ]),
      ]),
    );
  }
}

class _Portrait extends StatelessWidget {
  const _Portrait(this.user);

  final ProfileModel? user;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final name = '${user?.fName ?? ''} ${user?.lName ?? ''}'.trim();
    void open() {
      if (user != null) {
        RouterHelper.getProfileScreen1Route(action: RouteAction.push);
      }
    }

    return InkWell(
      onTap: open,
      borderRadius: look.stageCorners,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(18, 18, 14, 20),
        child: Row(children: [
          LavkooWindow(
            outline: const NicheOutline(),
            child: SizedBox(
              width: 82,
              height: 102,
              child: ColoredBox(
                color: look.garden.strongFill,
                child: LavkooPictureOrLetter(
                    name: name,
                    picture: user?.imageFullUrl?.path,
                    fit: BoxFit.cover),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Expanded(
                    child: Text(name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tajawalBlack.copyWith(
                            fontSize: 26, height: 1.2, color: palette.text)),
                  ),
                  const SizedBox(width: 8),
                  LavkooRoundButton(
                      icon: Icons.edit_outlined,
                      label: getTranslated('profile', context)!,
                      onTap: open),
                ]),
                const SizedBox(height: 6),
                Text(user?.email ?? user?.phone ?? '',
                    textDirection: TextDirection.ltr,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: textRegular.copyWith(
                        fontSize: 14,
                        height: 1.4,
                        color: look.garden.secondInk)),
              ],
            ),
          ),
        ]),
      ),
    );
  }
}

class _WayIn extends StatelessWidget {
  const _WayIn();

  @override
  Widget build(BuildContext context) => LavkooStage(
        light: const StageLight(at: .84, spread: .7),
        margin: const EdgeInsets.fromLTRB(16, 4, 16, 18),
        padding: const EdgeInsetsDirectional.fromSTEB(20, 22, 12, 22),
        child: Builder(builder: (context) {
          final look = LavkooLook.of(context);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(getTranslated('welcome_to_shoppe', context)!,
                          style: tajawalBlack.copyWith(
                              fontSize: 26,
                              height: 1.25,
                              color: look.palette.text)),
                      const SizedBox(height: 6),
                      Text(getTranslated('what_an_account_is_for', context)!,
                          style: textRegular.copyWith(
                              fontSize: 15,
                              height: 1.6,
                              color: look.garden.secondInk)),
                    ],
                  ),
                ),
                const LavkooStill(LavkooScene.door, size: 126),
              ]),
              const SizedBox(height: 16),
              CustomButton(
                  buttonText: getTranslated('sign_in', context),
                  onTap: () => RouterHelper.getLoginRoute(
                      action: RouteAction.push,
                      fromPage: '${RouterHelper.dashboardScreen}?page=more')),
              const SizedBox(height: 10),
              CustomButton(
                  isBorder: true,
                  buttonText: getTranslated('sign_up', context),
                  onTap: () => RouterHelper.getAuthScreenRoute(
                      fromPage: '${RouterHelper.dashboardScreen}?page=more')),
            ],
          );
        }),
      );
}
