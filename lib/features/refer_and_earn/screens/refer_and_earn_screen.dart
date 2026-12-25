import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:flutter/services.dart';
import 'package:syriapharmacy/features/profile/controllers/profile_contrroller.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/app_constants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/utill/images.dart';
import 'package:syriapharmacy/features/refer_and_earn/widgets/refer_hint_view.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

class ReferAndEarnScreen extends StatefulWidget {
  const ReferAndEarnScreen({super.key});

  @override
  State<ReferAndEarnScreen> createState() => _ReferAndEarnScreenState();
}

class _ReferAndEarnScreenState extends State<ReferAndEarnScreen> {
  bool _isCopied = false;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final code =
        context.watch<ProfileController>().userInfoModel?.referCode ?? '';
    final List<String> hintList = [
      getTranslated("invite_your_friends", context) ?? "",
      '${getTranslated('they_register', context)} ${AppConstants.appName} ${getTranslated('with_special_offer', context)}',
      '${getTranslated('you_made_your_earning', context)}'
    ];

    return LavkooPage(
      title: getTranslated('refer_and_earn', context)!,
      bottom: LavkooActionBar(
        child: CustomButton(
            buttonText: getTranslated('share_the_code', context),
            onTap: () {
              final referCode =
                  Provider.of<ProfileController>(context, listen: false)
                          .userInfoModel
                          ?.referCode ??
                      '';
              final refSignup =
                  Provider.of<SplashController>(context, listen: false)
                          .configModel
                          ?.refSignup ??
                      '';
              final appName = AppConstants.appName;

              final shareText =
                  '${(getTranslated('referral_share_message', context) ?? 'Greetings, {app_name} is the best e-commerce platform in the country. If you are new, don’t forget to use "{refer_code}" as the referral code while signing up into {app_name}.').replaceAll('{app_name}', appName).replaceAll('{refer_code}', referCode)} '
                  '$refSignup$referCode';

              SharePlus.instance.share(ShareParams(text: shareText));
            }),
      ),
      slivers: [
        SliverList.list(children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: ExcludeSemantics(
                child: Image.asset(Images.referAndEarn, height: 170)),
          ),
          const SizedBox(height: 22),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(getTranslated('invite_friend_and_businesses', context)!,
                textAlign: TextAlign.center,
                style: tajawalBlack.copyWith(
                    fontSize: 22, height: 1.4, color: palette.text)),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(getTranslated('copy_your_code', context)!,
                textAlign: TextAlign.center,
                style: textRegular.copyWith(
                    fontSize: 15, height: 1.6, color: palette.mutedText)),
          ),
          const SizedBox(height: 22),
          LavkooPanel(
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(getTranslated('your_personal_code', context)!,
                          style: textRegular.copyWith(
                              fontSize: 13, color: palette.mutedText)),
                      const SizedBox(height: 4),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(code,
                              style: textBold.copyWith(
                                  fontSize: 24,
                                  letterSpacing: 2,
                                  color: palette.text)),
                        ),
                      ),
                    ]),
              ),
              const SizedBox(width: 12),
              TextButton.icon(
                onPressed: code.isEmpty
                    ? null
                    : () async {
                        await Clipboard.setData(ClipboardData(text: code));
                        if (mounted) setState(() => _isCopied = true);
                      },
                icon: Icon(_isCopied ? Icons.check_rounded : Icons.copy_rounded,
                    size: 20, color: palette.accent),
                label: Text(
                    getTranslated(_isCopied ? 'copied' : 'copy', context)!,
                    style:
                        textBold.copyWith(fontSize: 15, color: palette.accent)),
              ),
            ]),
          ),
          ReferHintView(hintList: hintList),
        ]),
      ],
    );
  }
}
