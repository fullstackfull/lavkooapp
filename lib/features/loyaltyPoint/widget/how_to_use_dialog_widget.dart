import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/splash/controllers/splash_controller.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The way of a point: from an order, into the bottle, and from there into the wallet.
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
          _Stop(LavkooScene.parcel, getTranslated('note_point_four', context)!),
          if (least != null)
            _Stop(
                LavkooScene.bottleLow,
                '${getTranslated('minimum', context)} $least '
                '${getTranslated('how_to_use_point_two', context)!}'),
          _Stop(LavkooScene.bottleFull,
              getTranslated('how_to_use_point_one', context)!),
        ]),
      ),
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop(this.scene, this.what);

  final LavkooScene scene;
  final String what;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(children: [
          LavkooStill(scene, size: 84),
          const SizedBox(width: 16),
          Expanded(
            child: Text(what,
                style: textMedium.copyWith(
                    fontSize: 16,
                    height: 1.55,
                    color: LavkooLook.of(context).palette.text)),
          ),
        ]),
      );
}
