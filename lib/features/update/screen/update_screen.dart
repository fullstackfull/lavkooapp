import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_notice.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/update_target.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher_string.dart';

class UpdateScreen extends StatelessWidget {
  const UpdateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LavkooNotice(
      picture: LavkooScene.parcelOpen.asset,
      title: getTranslated('update', context)!,
      note: getTranslated('your_app_is_deprecated', context)!,
      children: [
        CustomButton(
            buttonText: getTranslated('update_now', context)!, onTap: () async {
                  final List<String> targets = UpdateTarget.candidates(
                    control: Provider.of<SplashController>(context,
                            listen: false)
                        .configModel
                        ?.userAppVersionControl,
                    isIos: defaultTargetPlatform == TargetPlatform.iOS,
                  );

                  for (final String target in targets) {
                    if (await canLaunchUrlString(target)) {
                      await launchUrlString(target,
                          mode: LaunchMode.externalApplication);
                      return;
                    }
                  }

                  if (context.mounted) {
                    showCustomSnackBarWidget(
                        '${getTranslated('can_not_launch', context)!}  ${targets.join(', ')}',
                        context,
                        snackBarType: SnackBarType.error);
                  }
                }),
      ],
    );
  }
}
