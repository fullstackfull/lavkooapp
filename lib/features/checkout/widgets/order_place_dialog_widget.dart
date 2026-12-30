import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_even_lines.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_pane.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_stage.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// What became of a payment, said in the middle of the page: the scene of it on a small stage, and under it the words and the one way on.
class OrderPlaceDialogWidget extends StatelessWidget {
  final bool isFailed;

  /// The two rings apart where nothing else is said of a payment that did not go through.
  final LavkooScene? scene;
  final String? title;
  final String? description;

  /// Another way on than closing it, for whoever has something to look at first.
  final String? way;
  final VoidCallback? onWay;
  const OrderPlaceDialogWidget(
      {super.key,
      this.isFailed = false,
      this.scene,
      required this.title,
      required this.description,
      this.way,
      this.onWay});

  static const double _stageHeight = 158;

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final corner = look.stageCorners.topLeft;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
      child: LavkooPane(
        kind: PaneKind.solid,
        outline: RoundOutline(look.stageCorners),
        padding: EdgeInsets.zero,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            LavkooStage(
              outline: RoundOutline(BorderRadius.vertical(top: corner)),
              light: const StageLight(floor: .86, spread: .6),
              padding: const EdgeInsets.only(top: 20, bottom: 8),
              child: SizedBox(
                height: _stageHeight - 28,
                width: double.infinity,
                child: LavkooStill(
                    scene ??
                        (isFailed ? LavkooScene.ringsApart : LavkooScene.rings),
                    size: _stageHeight - 28),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
              child: Column(children: [
                LavkooEvenLines(Text(title!,
                    textAlign: TextAlign.center,
                    style: tajawalBlack.copyWith(
                        fontSize: 21, height: 1.35, color: palette.text))),
                const SizedBox(height: 8),
                LavkooEvenLines(Text(description!,
                    textAlign: TextAlign.center,
                    style: textRegular.copyWith(
                        fontSize: 15, height: 1.7, color: palette.mutedText))),
                const SizedBox(height: 20),
                if (way case final String way?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: SizedBox(
                      width: double.infinity,
                      child: CustomButton(
                          buttonText: way,
                          onTap: () {
                            Navigator.pop(context);
                            onWay?.call();
                          }),
                    ),
                  ),
                SizedBox(
                  width: double.infinity,
                  child: CustomButton(
                      isBorder: way != null,
                      buttonText: getTranslated('ok', context),
                      onTap: () => Navigator.pop(context)),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}
