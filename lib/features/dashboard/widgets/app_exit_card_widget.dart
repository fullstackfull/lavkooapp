import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_parts.dart';
import 'package:flutter/services.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';

class AppExitCard extends StatelessWidget {
  const AppExitCard({super.key});

  @override
  Widget build(BuildContext context) {
    return LavkooConfirm(
      picture: const LavkooMark(icon: Icons.logout_rounded, size: 64),
      title: getTranslated('close_the_app', context)!,
      note: getTranslated('do_you_want_to_close_and_exit_app', context),
      confirm: getTranslated('exit', context)!,
      onConfirm: () => SystemNavigator.pop(),
    );
  }
}
