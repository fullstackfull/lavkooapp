import 'package:flutter/material.dart';
import 'package:syriapharmacy/common/basewidget/custom_button_widget.dart';
import 'package:syriapharmacy/common/basewidget/custom_image_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_price.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_choice.dart';
import 'package:syriapharmacy/features/product_details/domain/models/product_details_model.dart';
import 'package:syriapharmacy/features/product_details/widgets/choice_price.dart';
import 'package:syriapharmacy/features/product_details/widgets/shade_pan.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_outline.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_window.dart';

/// Every shade of a product under each other. It answers the place of the one that is chosen, and nothing when it is closed.
class EveryShadeSheet extends StatefulWidget {
  const EveryShadeSheet({super.key, required this.choice});

  /// What is chosen now: the shades are priced in the same options.
  final ProductChoice choice;

  static Future<int?> open(BuildContext context,
          {required ProductChoice choice}) =>
      showModalBottomSheet<int>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => EveryShadeSheet(choice: choice),
      );

  @override
  State<EveryShadeSheet> createState() => _EveryShadeSheetState();
}

class _EveryShadeSheetState extends State<EveryShadeSheet> {
  static const double _row = 84;

  late int _chosen = widget.choice.shade;
  late final ScrollController _scroll = ScrollController(
      initialScrollOffset: ((_chosen - 1) * _row).clamp(0, 1e6));

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final look = LavkooLook.of(context);
    final shades = widget.choice.product.colors!;

    return LavkooSheet(
      title: getTranslated('choose_your_shade', context),
      trailing: Text('${shades.length}',
          style: look.figure(20, color: look.palette.mutedText)),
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
    final choice = widget.choice.copyWith(shade: index);
    final isThere = choice.isOffered && !choice.isGone;

    return LavkooChoice(
      title: '${index + 1}  ${shade.name ?? shade.code}',
      subtitle: getTranslated(isThere ? 'in_stock' : 'out_of_stock', context),
      isChosen: index == _chosen,
      onTap: () => setState(() => _chosen = index),
      leading: Opacity(
        opacity: isThere ? 1 : .5,
        child: _Swatch(shade: shade, picture: choice.picture),
      ),
      trailing: choice.isOffered
          ? Opacity(opacity: isThere ? 1 : .5, child: _price(choice))
          : null,
    );
  }

  Widget _price(ProductChoice choice) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            LavkooMoney(writtenPriceOf(context, choice), size: 18),
            if (choice.discount > 0)
              LavkooFormerPrice(
                  PriceConverter.convertPrice(context, choice.price)),
          ]);
}

/// The shade on its picture where the shop has one, or as a pan of its colour.
class _Swatch extends StatelessWidget {
  const _Swatch({required this.shade, required this.picture});

  final ColorModel shade;
  final String? picture;

  @override
  Widget build(BuildContext context) {
    Widget pan(double size) => CustomPaint(
        size: Size.square(size),
        painter: PanOfColour(ShadePan.colourOf(shade.code),
            look: LavkooLook.of(context)));

    return SizedBox.square(
      dimension: 54,
      child: picture == null
          ? Center(child: pan(54))
          : Stack(clipBehavior: Clip.none, children: [
              LavkooWindow(
                outline: RoundOutline(LavkooLook.of(context).innerCorners),
                child: CustomImageWidget(
                    width: 54, height: 54, fit: BoxFit.cover, image: picture!),
              ),
              PositionedDirectional(end: -6, bottom: -6, child: pan(28)),
            ]),
    );
  }
}
