import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/page/lavkoo_brand.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_hanging.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';
import 'package:syriapharmacy/theme/experience/words_direction.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The sign of a brand over the shelf of its products, on two cords.
class BrandSign extends StatelessWidget {
  const BrandSign({super.key, required this.name, required this.mark});

  final String name;
  final String? mark;

  static const double _cords = 34;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);

    return Semantics(
      header: true,
      label: name,
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
          child: LavkooHanging(
            child: CustomPaint(
              foregroundPainter: CordsPainter(look.garden.sand,
                  drop: _cords, from: .2, hasEyes: true),
              child: Padding(
                padding: const EdgeInsets.only(top: _cords),
                child: LavkooStage(
                  outline: RoundOutline.all(28),
                  light: const StageLight(at: .5, floor: .9),
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    LavkooWindow(
                      outline: RoundOutline.all(18),
                      isDimmed: false,
                      child: SizedBox.square(
                        dimension: 84,
                        child: LavkooMarkPlate(name: name, mark: mark),
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textDirection: directionOf(name),
                        textAlign: beginningOf(context),
                        style: tajawalBlack.copyWith(
                            fontSize: 28,
                            height: 1.25,
                            color: look.night.palette.text),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
