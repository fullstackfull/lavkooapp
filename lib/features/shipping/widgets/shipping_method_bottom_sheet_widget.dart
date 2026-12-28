import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:syriapharmacy/common/basewidget/lavkoo_button.dart';
import 'package:syriapharmacy/common/basewidget/show_custom_snakbar_widget.dart';
import 'package:syriapharmacy/common/page/lavkoo_figures.dart';
import 'package:syriapharmacy/common/page/lavkoo_page.dart';
import 'package:syriapharmacy/common/page/lavkoo_sheet.dart';
import 'package:syriapharmacy/common/page/lavkoo_skeleton.dart';
import 'package:syriapharmacy/features/shipping/controllers/shipping_controller.dart';
import 'package:syriapharmacy/features/shipping/domain/models/shipping_method_model.dart';
import 'package:syriapharmacy/helper/price_converter.dart';
import 'package:syriapharmacy/localization/language_constrants.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_look.dart';
import 'package:syriapharmacy/theme/experience/lavkoo_scene.dart';
import 'package:syriapharmacy/utill/custom_themes.dart';

/// The ways an order can be sent: the van, how long each takes and what it costs. The sheet stays
/// until the shop has taken the choice.
class ShippingMethodBottomSheetWidget extends StatefulWidget {
  final String? groupId;
  final int? sellerId;
  final int sellerIndex;
  const ShippingMethodBottomSheetWidget(
      {super.key,
      required this.groupId,
      required this.sellerId,
      required this.sellerIndex});

  @override
  ShippingMethodBottomSheetWidgetState createState() =>
      ShippingMethodBottomSheetWidgetState();
}

class ShippingMethodBottomSheetWidgetState
    extends State<ShippingMethodBottomSheetWidget> {
  late int _chosen = context
          .read<ShippingController>()
          .shippingList
          ?.elementAtOrNull(widget.sellerIndex)
          ?.shippingIndex ??
      0;
  bool _isTaking = false;

  Future<void> _take(ShippingController shipping) async {
    if (_chosen < 0) {
      showCustomSnackBarWidget(
          getTranslated('select_shipping_method', context), context,
          snackBarType: SnackBarType.warning);
      return;
    }
    shipping.setSelectedShippingMethod(_chosen, widget.sellerIndex);
    if (shipping.isLoading) return;
    setState(() => _isTaking = true);
    await shipping.addShippingMethod(
        context,
        shipping
            .shippingList![widget.sellerIndex].shippingMethodList![_chosen].id,
        widget.groupId);
  }

  @override
  Widget build(BuildContext context) {
    final shipping = context.watch<ShippingController>();
    final ways = shipping.shippingList
        ?.elementAtOrNull(widget.sellerIndex)
        ?.shippingMethodList;
    final isWaiting = !_isTaking && (shipping.isLoading || ways == null);

    return LavkooSheet(
      scene: LavkooScene.van,
      title: getTranslated('choose_a_method_for_your_delivery', context),
      action: isWaiting || ways!.isEmpty
          ? null
          : LavkooButton(
              look: LavkooLook.of(context),
              label: getTranslated('select', context)!,
              stage: _isTaking ? ButtonStage.working : ButtonStage.ready,
              onTap: () => _take(shipping)),
      child: isWaiting
          ? const LavkooSkeleton(count: 2, height: 64)
          : ways!.isEmpty
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                  child: Text(
                      getTranslated('no_shipping_method_available', context)!,
                      textAlign: TextAlign.center,
                      style: textRegular.copyWith(
                          fontSize: 14.5,
                          color: LavkooLook.of(context).palette.mutedText)),
                )
              : Column(children: [
                  for (final (index, way) in ways.indexed)
                    _way(context, way, index),
                ]),
    );
  }

  Widget _way(BuildContext context, ShippingMethodModel way, int index) =>
      LavkooChoice(
        margin: const EdgeInsets.fromLTRB(
            LavkooPage.gutter, 0, LavkooPage.gutter, 10),
        title: way.title ?? '',
        subtitle: [
          getTranslated('shipping_time', context),
          // It is written in the language of whoever set it up.
          '\u2068${way.duration ?? ''}\u2069',
        ].join(': '),
        isChosen: _chosen == index,
        onTap: _isTaking ? null : () => setState(() => _chosen = index),
        trailing: LavkooMoney(PriceConverter.convertPrice(context, way.cost),
            size: 19, color: LavkooLook.of(context).palette.text),
      );
}
