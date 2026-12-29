import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The ways of paying, each with what stands for it.
enum PaymentWay {
  atTheDoor(LavkooScene.door),
  wallet(LavkooScene.bottleFull),
  online(LavkooScene.card),
  transfer(LavkooScene.receipt);

  const PaymentWay(this.scene);

  final LavkooScene scene;
}

/// What is to be paid, beside a picture of the way that is chosen for it. The picture changes with the choice.
class PaymentStage extends StatelessWidget {
  const PaymentStage(
      {super.key,
      required this.amount,
      required this.way,
      this.label,
      this.what});

  /// As it is written.
  final String amount;

  /// What the amount is, where it is not simply the total.
  final String? label;

  /// What is paid with it.
  final Widget? what;

  /// Null while none is chosen.
  final PaymentWay? way;

  static const double _sceneSize = 112;

  @override
  Widget build(BuildContext context) {
    final night = LavkooLook.of(context).night;
    final motion = LavkooMotion.of(context);

    return LavkooStage(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 12, 8),
      light: const StageLight(at: .8, floor: .82, spread: .5, strength: .85),
      child: Row(children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label ?? getTranslated('total_payable', context)!,
                  style: textMedium.copyWith(
                      fontSize: 13.5,
                      height: 1.4,
                      color: night.garden.sandBright)),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: LavkooMoney(amount, size: 31, color: night.palette.text),
              ),
              if (what case final what?) ...[const SizedBox(height: 10), what],
            ],
          ),
        ),
        const SizedBox(width: 8),
        SizedBox.square(
          dimension: _sceneSize,
          child: AnimatedSwitcher(
            duration: motion.duration * .8,
            child: LavkooStill(way?.scene ?? LavkooScene.rings,
                key: ValueKey(way), size: _sceneSize),
          ),
        ),
      ]),
    );
  }
}
