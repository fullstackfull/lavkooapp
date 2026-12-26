import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/crossed_out_text.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_directionality_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/what_a_choice_costs.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// Every shade of a product under each other. It answers the place of the one that is chosen, and nothing when it is closed.
class EveryShadeSheet extends StatefulWidget {
  const EveryShadeSheet(
      {super.key,
      required this.product,
      required this.chosen,
      required this.options});

  final ProductDetailsModel product;
  final int chosen;
  final List<int> options;

  static Future<int?> open(BuildContext context,
          {required ProductDetailsModel product,
          required int chosen,
          required List<int> options}) =>
      showModalBottomSheet<int>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) =>
            EveryShadeSheet(product: product, chosen: chosen, options: options),
      );

  static Color colorOf(ColorModel shade) =>
      Color(int.parse('0xff${shade.code!.substring(1, 7)}'));

  @override
  State<EveryShadeSheet> createState() => _EveryShadeSheetState();
}

class _EveryShadeSheetState extends State<EveryShadeSheet> {
  static const double _row = 84;

  late int _chosen = widget.chosen;
  late final ScrollController _scroll = ScrollController(
      initialScrollOffset: ((widget.chosen - 1) * _row).clamp(0, 1e6));

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  String? _pictureOf(ColorModel shade) {
    final code = shade.code!.substring(1, 7).toLowerCase();
    return (widget.product.colorImagesFullUrl ?? const [])
        .where((picture) => picture.color?.toLowerCase() == code)
        .firstOrNull
        ?.imageName
        ?.path;
  }

  @override
  Widget build(BuildContext context) {
    final palette = LavkooLook.of(context).palette;
    final shades = widget.product.colors!;

    return LavkooSheet(
      title: getTranslated('choose_your_shade', context),
      trailing: Text('${shades.length}',
          style: textMedium.copyWith(fontSize: 15, color: palette.mutedText)),
      isScrolled: false,
      action: CustomButton(
          buttonText: getTranslated('choose_this_shade', context),
          onTap: () => Navigator.of(context).pop(_chosen)),
      child: ListView.builder(
        controller: _scroll,
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        itemCount: shades.length,
        itemBuilder: (context, index) => _shade(shades[index], index),
      ),
    );
  }

  Widget _shade(ColorModel shade, int index) {
    final look = LavkooLook.of(context);
    final palette = look.palette;
    final cost = ChoiceCost.of(context, widget.product,
        shade: index, options: widget.options);
    final isThere = cost?.isThere ?? false;
    final picture = _pictureOf(shade);
    final dot = DecoratedBox(
        decoration: BoxDecoration(
            shape: picture == null ? BoxShape.rectangle : BoxShape.circle,
            borderRadius: picture == null ? look.innerCorners : null,
            color: EveryShadeSheet.colorOf(shade),
            border: Border.all(
                width: picture == null ? 1 : 2,
                color: picture == null ? palette.border : palette.surface)));

    return LavkooChoice(
      title: '${index + 1}  ${shade.name ?? shade.code}',
      subtitle: getTranslated(isThere ? 'in_stock' : 'out_of_stock', context),
      isChosen: index == _chosen,
      onTap: () => setState(() => _chosen = index),
      leading: Opacity(
        opacity: isThere ? 1 : .5,
        child: SizedBox.square(
          dimension: 54,
          child: picture == null
              ? dot
              : Stack(clipBehavior: Clip.none, children: [
                  ClipRRect(
                      borderRadius: look.innerCorners,
                      child: CustomImageWidget(
                          width: 54,
                          height: 54,
                          fit: BoxFit.cover,
                          image: picture)),
                  PositionedDirectional(
                      end: -4,
                      bottom: -4,
                      child: SizedBox.square(dimension: 20, child: dot)),
                ]),
        ),
      ),
      trailing: cost == null
          ? null
          : Opacity(
              opacity: isThere ? 1 : .5,
              child: CustomDirectionalityWidget(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(cost.price,
                          style: robotoBold.copyWith(
                              fontSize: 14.5, color: palette.primary)),
                      if (cost.before case final before?)
                        CrossedOutText(before,
                            style: textRegular.copyWith(
                                fontSize: 12, color: palette.mutedText)),
                    ]),
              ),
            ),
    );
  }
}
