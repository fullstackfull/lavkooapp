import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';

import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';
import 'package:provider/provider.dart';

class HowToUseDialogWidget extends StatelessWidget {
  const HowToUseDialogWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final least =
        context.read<SplashController>().configModel?.loyaltyPointMinimumPoint;

    return LavkooSheet(
      title: getTranslated('how_to_use', context),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        child: Column(children: [
          PointWithTextWidget(
              text: getTranslated('how_to_use_point_one', context)!),
          PointWithTextWidget(
              text: '${getTranslated('minimum', context)} $least '
                  '${getTranslated('how_to_use_point_two', context)!}'),
        ]),
      ),
    );
  }
}

/// One thing worth knowing, among others.
class PointWithTextWidget extends StatelessWidget {
  const PointWithTextWidget({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(top: 3),
          child: Icon(Icons.check_circle_outline_rounded,
              size: 18, color: palette.accent),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text,
              style: textRegular.copyWith(
                  fontSize: 14, height: 1.6, color: palette.text)),
        ),
      ]),
    );
  }
}
