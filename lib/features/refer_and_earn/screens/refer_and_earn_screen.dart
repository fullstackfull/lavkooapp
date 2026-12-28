import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_ticket.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/refer_and_earn/widgets/refer_hint_view.dart';
import 'package:syriapharmacy/features/refer_and_earn/widgets/two_friends.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Two friends and the rings that join them, the code they are joined by, and how it goes.
class ReferAndEarnScreen extends StatelessWidget {
  const ReferAndEarnScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final code =
        context.watch<ProfileController>().userInfoModel?.referCode ?? '';

    return LavkooPage(
      title: getTranslated('refer_and_earn', context)!,
      bottom: LavkooActionBar(
        child: CustomButton(
            buttonText: getTranslated('share_the_code', context),
            onTap: code.isEmpty ? null : () => _share(context, code)),
      ),
      slivers: [
        SliverList.list(children: [
          const TwoFriends(),
          if (code.isNotEmpty) _CodeTicket(code),
          const SizedBox(height: 24),
          ReferHintView(hintList: [
            getTranslated('invite_your_friends', context)!,
            '${getTranslated('they_register', context)} ${AppConstants.appName} '
                '${getTranslated('with_special_offer', context)}',
            getTranslated('you_made_your_earning', context)!,
          ]),
        ]),
      ],
    );
  }

  void _share(BuildContext context, String code) {
    final signUp =
        context.read<SplashController>().configModel?.refSignup ?? '';
    final words = getTranslated('referral_share_message', context)!
        .replaceAll('{app_name}', AppConstants.appName)
        .replaceAll('{refer_code}', code);

    SharePlus.instance.share(ShareParams(text: '$words $signUp$code'));
  }
}

class _CodeTicket extends StatelessWidget {
  const _CodeTicket(this.code);

  final String code;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: LavkooTicket.standing(
          footHeight: 82,
          foot: Padding(
            padding: const EdgeInsets.fromLTRB(22, 10, 22, 16),
            child: LavkooCode(code, size: 22),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
            child: Text(getTranslated('your_personal_code', context)!,
                textAlign: TextAlign.center,
                style: textBold.copyWith(
                    fontSize: 16,
                    height: 1.4,
                    color: LavkooLook.of(context).palette.text)),
          ),
        ),
      );
}
