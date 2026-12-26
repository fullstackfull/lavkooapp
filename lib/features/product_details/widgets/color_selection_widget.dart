import 'package:flutter/material.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_motion.dart';
import 'package:syriapharmacy/features/product_details/controllers/product_details_controller.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/every_shade_sheet.dart';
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
        if (LavkooLook.of(context).components.listsShades)
          LayoutBuilder(builder: (context, room) => _line(room.maxWidth))
        else
          Wrap(spacing: 4, runSpacing: 4, children: [
            for (final (index, color) in colors.indexed) _dot(index, color),
          ]),
      ]),
    );
  }

  /// As many as there is room for, the chosen one always among them, and how many more there are.
  Widget _line(double room) {
    const dot = 52.0, more = 64.0;
    final look = LavkooLook.of(context);
    final colors = widget.product.colors!;
    final chosen = widget.detailsController.variantIndex ?? 0;
    final isWhole = colors.length * dot <= room;
    final fit = isWhole
        ? colors.length
        : ((room - more) ~/ dot).clamp(1, colors.length);

    return Row(children: [
      for (var place = 0; place < fit; place++) ...[
        if (place == fit - 1 && chosen >= fit)
          _dot(chosen, colors[chosen])
        else
          _dot(place, colors[place]),
        const SizedBox(width: 4),
      ],
      if (!isWhole)
        Semantics(
          button: true,
          label: getTranslated('see_every_shade', context),
          excludeSemantics: true,
          child: InkWell(
            onTap: _openTheList,
            borderRadius: BorderRadius.circular(22),
            child: Container(
              constraints: const BoxConstraints(minWidth: 52, minHeight: 44),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: look.palette.border, width: 1.5)),
              child: Text('+${colors.length - fit}',
                  textDirection: TextDirection.ltr,
                  style: textBold.copyWith(
                      fontSize: 14, color: look.palette.primary)),
            ),
          ),
        ),
    ]);
  }

  Future<void> _openTheList() async {
    final details = widget.detailsController;
    final chosen = await EveryShadeSheet.open(context,
        product: widget.product,
        chosen: details.variantIndex ?? 0,
        options: details.variationIndex ?? const []);
    if (chosen != null && mounted) {
      details.setCartVariantIndex(1, chosen, context);
    }
  }

  Widget _dot(int index, ColorModel color) {
    final palette = LavkooLook.of(context).palette;
    final chosen = widget.detailsController.variantIndex ?? 0;

    return Semantics(
      button: true,
      selected: index == chosen,
      label: color.name,
      child: InkResponse(
        radius: 26,
        onTap: () =>
            widget.detailsController.setCartVariantIndex(1, index, context),
        child: AnimatedContainer(
          duration: LavkooMotion.of(context).duration * .5,
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                  width: 2,
                  color:
                      index == chosen ? palette.primary : Colors.transparent)),
          child: DecoratedBox(
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: EveryShadeSheet.colorOf(color),
                border: Border.all(color: palette.border)),
          ),
        ),
      ),
    );
  }
}
