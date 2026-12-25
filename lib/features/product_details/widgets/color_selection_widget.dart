import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

class ColorSelectionWidget extends StatefulWidget {
  final ProductDetailsModel product;
  final ProductDetailsController detailsController;
  const ColorSelectionWidget(
      {super.key, required this.product, required this.detailsController});

  @override
  State<ColorSelectionWidget> createState() => _ColorSelectionWidgetState();
}

class _ColorSelectionWidgetState extends State<ColorSelectionWidget> {
  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final colors = widget.product.colors!;
    final chosen = widget.detailsController.variantIndex ?? 0;
    final name = colors[chosen].name ?? '';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(getTranslated('color', context) ?? '',
              style: textBold.copyWith(fontSize: 15, color: palette.text)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(name,
                style: textRegular.copyWith(
                    fontSize: 14, color: palette.mutedText)),
          ),
        ]),
        const SizedBox(height: 6),
        Wrap(spacing: 4, runSpacing: 4, children: [
          for (final (index, color) in colors.indexed)
            Semantics(
              button: true,
              selected: index == chosen,
              label: color.name,
              child: InkResponse(
                radius: 26,
                onTap: () => widget.detailsController
                    .setCartVariantIndex(1, index, context),
                child: AnimatedContainer(
                  duration: LavkooMotion.of(context).duration * .5,
                  width: 48,
                  height: 48,
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          width: 2,
                          color: index == chosen
                              ? palette.primary
                              : Colors.transparent)),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(
                            int.parse('0xff${color.code!.substring(1, 7)}')),
                        border: Border.all(color: palette.border)),
                  ),
                ),
              ),
            ),
        ]),
      ]),
    );
  }
}
