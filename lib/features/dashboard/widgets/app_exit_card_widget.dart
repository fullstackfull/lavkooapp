import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';

/// Asked before the app is left by the way back.
class AppExitCard extends StatelessWidget {
  const AppExitCard({super.key});

  @override
  Widget build(BuildContext context) => LavkooConfirm(
        scene: LavkooScene.bagFull,
        title: getTranslated('close_the_app', context)!,
        note: getTranslated('do_you_want_to_close_and_exit_app', context),
        confirm: getTranslated('exit', context)!,
        onConfirm: () => SystemNavigator.pop(),
      );
}
