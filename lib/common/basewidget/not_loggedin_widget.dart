import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:lottie/lottie.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/helper/route_healper.dart';

class NotLoggedInWidget extends StatelessWidget {
  final String? message;
  final String fromPage;
  final VoidCallback? onLoginSuccess;
  const NotLoggedInWidget(
      {super.key, this.message, required this.fromPage, this.onLoginSuccess});

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 168,
              height: 168,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: palette.surfaceAlt, shape: BoxShape.circle),
              child: SizedBox.square(
                dimension: 116,
                child: Lottie.asset('assets/lottie/login_required.json',
                    controller: LavkooMotion.stillFrame(context)),
              ),
            ),
            const SizedBox(height: 22),
            Text(getTranslated('please_login', context)!,
                textAlign: TextAlign.center,
                style:
                    tajawalBlack.copyWith(fontSize: 22, color: palette.text)),
            const SizedBox(height: 8),
            Text(message ?? '${getTranslated('need_to_login', context)}',
                textAlign: TextAlign.center,
                style: textRegular.copyWith(
                    fontSize: 14, height: 1.6, color: palette.mutedText)),
            const SizedBox(height: 24),
            CustomButton(
              buttonText: '${getTranslated('login', context)}',
              onTap: () => RouterHelper.getLoginRoute(
                  fromPage: fromPage, onLoginSuccess: onLoginSuccess),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => RouterHelper.getDashboardRoute(
                  action: RouteAction.push, page: 'home'),
              style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
              child: Text(getTranslated('back_to_home', context)!,
                  style:
                      textBold.copyWith(fontSize: 14, color: palette.primary)),
            ),
          ]),
        ),
      ),
    );
  }
}
