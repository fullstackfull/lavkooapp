import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/basewidget/not_logged_in_bottom_sheet_widget.dart';
import 'package:syriapharmacy/features/auth/controllers/auth_controller.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/helper/route_healper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/images.dart';

/// Whose account it is, on the colour of the shop. A guest is offered to come in.
class ProfileInfoSectionWidget extends StatelessWidget {
  const ProfileInfoSectionWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final user = context.watch<ProfileController>().userInfoModel;
    final isGuest = !context.watch<AuthController>().isLoggedIn();
    final name = '${user?.fName ?? ''} ${user?.lName ?? ''}'.trim();

    void open() {
      if (isGuest) {
        showModalBottomSheet(
            backgroundColor: Colors.transparent,
            context: context,
            builder: (_) => const NotLoggedInBottomSheetWidget(
                fromPage: RouterHelper.profileScreen1));
      } else if (user != null) {
        RouterHelper.getProfileScreen1Route(action: RouteAction.push);
      }
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
      child: Material(
        color: palette.primary,
        borderRadius: look.cardCorners,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: open,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(children: [
              Container(
                width: 64,
                height: 64,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: palette.accent, width: 2)),
                child: ClipOval(
                  child: isGuest
                      ? Image.asset(Images.guestProfile, fit: BoxFit.cover)
                      : CustomImageWidget(
                          image: user?.imageFullUrl?.path ?? '',
                          fit: BoxFit.cover,
                          placeholder: Images.guestProfile),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(isGuest ? getTranslated('guest', context)! : name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tajawalBlack.copyWith(
                            fontSize: 20,
                            height: 1.3,
                            color: palette.onPrimary)),
                    Text(
                        isGuest
                            ? getTranslated('welcome_to_shoppe', context)!
                            : user?.email ?? user?.phone ?? '',
                        maxLines: isGuest ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: textRegular.copyWith(
                            fontSize: 13,
                            height: 1.5,
                            color: palette.onPrimary.withValues(alpha: .85))),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                constraints: const BoxConstraints(minHeight: 36),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                    color: palette.accent,
                    borderRadius: BorderRadius.circular(
                        look.shape.radiusButton.clamp(0, 18))),
                child: Text(
                    getTranslated(
                        isGuest ? 'sign_in' : 'my_activity', context)!,
                    style: textBold.copyWith(
                        fontSize: 13, color: palette.onAccent)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
