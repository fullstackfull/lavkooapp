import 'package:flutter/material.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';
import 'package:syriapharmacy/helper/color_helper.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// A few of a product's shades to choose from on its card, and how many more there are. The chosen
/// one is told by a ring and a tick, never by its colour alone.
class LavkooShadePicker extends StatelessWidget {
  const LavkooShadePicker({
    super.key,
    required this.shades,
    required this.picked,
    required this.onPick,
    required this.onMore,
  });

  /// As many as a finger can choose between on the narrowest card, the same as on the website.
  static const int most = 3;
  static const double height = 44;

  final List<ProductColors> shades;
  final String? picked;
  final ValueChanged<String?> onPick;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final drawn = [
      for (final shade in shades)
        if (ColorHelper.hexCodeToColor(shade.code) case final color?)
          (shade, color),
    ].take(most).toList();
    final more = shades.length - drawn.length;

    return SizedBox(
      height: height,
      child: Semantics(
        container: true,
        explicitChildNodes: true,
        label: getTranslated('shades', context),
        child: Row(children: [
          for (final (shade, color) in drawn)
            Flexible(
                child: _dot(context, shade, color,
                    isPicked: shade.code == picked)),
          if (more > 0)
            Flexible(
              child: Semantics(
                button: true,
                label: getTranslated('see_all_shades', context),
                excludeSemantics: true,
                onTap: onMore,
                child: InkResponse(
                  onTap: onMore,
                  radius: height / 2,
                  child: SizedBox(
                    width: height,
                    height: height,
                    child: Center(
                      child: Text('+$more',
                          textDirection: TextDirection.ltr,
                          style: textBold.copyWith(
                              fontSize: 13,
                              color: LavkooLook.of(context).palette.text)),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _dot(BuildContext context, ProductColors shade, Color color,
      {required bool isPicked}) {
    void pick() => onPick(isPicked ? null : shade.code);
    final palette = LavkooLook.of(context).palette;

    return Semantics(
      button: true,
      selected: isPicked,
      label: shade.name ?? shade.code,
      excludeSemantics: true,
      onTap: pick,
      child: InkResponse(
        onTap: pick,
        radius: height / 2,
        child: SizedBox(
          width: height,
          height: height,
          child: Center(
            child: AnimatedContainer(
              duration: LavkooMotion.of(context).duration * .4,
              width: isPicked ? 30 : 23,
              height: isPicked ? 30 : 23,
              padding: EdgeInsets.all(isPicked ? 3 : 0),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    width: isPicked ? 2 : 1,
                    color: isPicked ? palette.primary : palette.border),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: isPicked
                    ? Icon(Icons.check_rounded,
                        size: 14,
                        color: ThemeData.estimateBrightnessForColor(color) ==
                                Brightness.dark
                            ? Colors.white
                            : Colors.black87)
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
