import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The sand has run out: a shop for trying things begins anew after a while, and whoever was signed in is no longer.
class DemoResetDialogWidget extends StatelessWidget {
  const DemoResetDialogWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;

    return LavkooStage(
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const LavkooStill(LavkooScene.hourglass, size: 132),
        const SizedBox(height: 14),
        Semantics(
          header: true,
          child: Text(getTranslated('session_time_out', context)!,
              textAlign: TextAlign.center,
              style: tajawalBlack.copyWith(
                  fontSize: 23, height: 1.35, color: night.palette.text)),
        ),
        const SizedBox(height: 6),
        Text(getTranslated('though_it_is_demo_text', context)!,
            textAlign: TextAlign.center,
            style: textRegular.copyWith(
                fontSize: 15, height: 1.6, color: night.garden.secondInk)),
        const SizedBox(height: 20),
        CustomButton(
            buttonText: getTranslated('ok', context),
            onTap: () => Navigator.of(context).pop()),
      ]),
    );
  }
}
